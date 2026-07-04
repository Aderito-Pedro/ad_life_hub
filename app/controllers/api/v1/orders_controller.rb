module Api
  module V1
    class OrdersController < ApplicationController
      include Authenticable

      def index
        orders = policy_scope(Order).includes(:order_items).order(created_at: :desc)
        pagy, orders = pagy(orders)

        render json: { orders: orders.map { |order| order_payload(order) }, meta: pagy_metadata(pagy) }, status: :ok
      end

      def show
        order = Order.find(params[:id])
        authorize order

        render json: { order: order_payload(order) }, status: :ok
      end

      def create
        authorize Order

        order = Orders::CreateFromCart.new(user: current_user, delivery_address: params[:delivery_address]).call
        render json: { message: "Pedido criado com sucesso", order: order_payload(order) }, status: :created
      rescue Orders::CreateFromCart::EmptyCartError
        render json: { error: "O carrinho está vazio" }, status: :unprocessable_entity
      rescue Orders::CreateFromCart::InsufficientStockError => e
        render json: { error: e.message }, status: :unprocessable_entity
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
          created_at: order.created_at,
          items: order.order_items.map { |item| { product_id: item.product_id, quantity: item.quantity, subtotal: item.subtotal } }
        }
      end
    end
  end
end
