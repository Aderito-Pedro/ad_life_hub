module Api
  module V1
    class OrdersController < ApplicationController
      include Authenticable

      def create
        cart_items = current_user.cart_items.includes(:product)
        return render json: { error: "O carrinho está vazio" }, status: :unprocessable_entity if cart_items.empty?

        order = current_user.orders.create!(
          status: "pending",
          payment_status: "unpaid",
          delivery_address: params[:delivery_address] || "Endereço não informado",
          delivery_fee: 1500,
          total_amount: cart_items.sum { |item| item.quantity * item.product.price }
        )

        cart_items.each do |item|
          order.order_items.create!(
            product: item.product,
            quantity: item.quantity,
            unit_price: item.product.price,
            subtotal: item.quantity * item.product.price
          )
        end

        order.create_delivery!(status: "pending", tracking_code: "DLV-#{order.id.to_s.rjust(6, '0')}")
        cart_items.destroy_all

        render json: {
          message: "Pedido criado com sucesso",
          order: order_payload(order)
        }, status: :created
      end

      private

      def order_payload(order)
        {
          id: order.id,
          status: order.status,
          payment_status: order.payment_status,
          total_amount: order.total_amount,
          delivery_fee: order.delivery_fee,
          delivery_address: order.delivery_address,
          items: order.order_items.map { |item| { product_id: item.product_id, quantity: item.quantity, subtotal: item.subtotal } }
        }
      end
    end
  end
end
