module Api
  module V1
    class PaymentsController < ApplicationController
      include Authenticable

      def create
        order = current_user.orders.find(params[:order_id])
        result = Payments::GatewayClient.create_payment(order: order, amount: order.total_amount)

        payment = order.build_payment(
          provider: result[:provider],
          status: result[:status],
          gateway_reference: result[:reference],
          amount: result[:amount],
          currency: result[:currency],
          metadata: { redirect_url: result[:redirect_url] }.to_json
        )

        payment.save!

        render json: { payment: payment_payload(payment) }, status: :created
      rescue ActiveRecord::RecordNotFound
        render json: { error: "Pedido não encontrado" }, status: :not_found
      rescue ActiveRecord::RecordInvalid => e
        render json: { errors: e.record.errors.full_messages }, status: :unprocessable_entity
      end

      private

      def payment_payload(payment)
        {
          id: payment.id,
          order_id: payment.order_id,
          provider: payment.provider,
          status: payment.status,
          gateway_reference: payment.gateway_reference,
          amount: payment.amount,
          currency: payment.currency
        }
      end
    end
  end
end
