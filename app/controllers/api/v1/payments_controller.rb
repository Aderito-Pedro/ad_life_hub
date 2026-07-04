module Api
  module V1
    class PaymentsController < ApplicationController
      include Authenticable

      def create
        order = policy_scope(Order).find(params[:order_id])
        authorize order, :pay?

        result = Payments::InitiatePayment.call(order: order)
        Audit::RecordEvent.call(action: "payments.initiated", user: current_user, auditable: result[:payment], request: request)

        render json: {
          payment: payment_payload(result[:payment]),
          redirect_url: result[:redirect_url]
        }, status: :created
      rescue ActiveRecord::RecordNotFound
        render json: { error: "Pedido não encontrado" }, status: :not_found
      rescue Payments::InitiatePayment::PaymentInProgressError => e
        render json: { error: e.message }, status: :conflict
      rescue ActiveRecord::RecordInvalid => e
        render json: { errors: e.record.errors.full_messages }, status: :unprocessable_entity
      end

      def show
        order = policy_scope(Order).find(params[:order_id])
        authorize order, :show?
        payment = order.payment

        return render(json: { error: "Nenhum pagamento encontrado para este pedido" }, status: :not_found) unless payment

        render json: { payment: payment_payload(payment, include_history: true) }, status: :ok
      rescue ActiveRecord::RecordNotFound
        render json: { error: "Pedido não encontrado" }, status: :not_found
      end

      def refund
        payment = Payment.find(params[:id])
        authorize payment, :refund?

        refund = Payments::RefundPayment.call(payment: payment, processed_by: current_user, reason: params[:reason])
        Audit::RecordEvent.call(action: "payments.refunded", user: current_user, auditable: payment, metadata: { reason: params[:reason] }, request: request)

        render json: { refund: refund_payload(refund), payment: payment_payload(payment.reload) }, status: :created
      rescue ActiveRecord::RecordNotFound
        render json: { error: "Pagamento não encontrado" }, status: :not_found
      rescue Payments::RefundPayment::NotRefundableError => e
        render json: { error: e.message }, status: :unprocessable_entity
      end

      private

      def payment_payload(payment, include_history: false)
        payload = {
          id: payment.id,
          order_id: payment.order_id,
          provider: payment.provider,
          status: payment.status,
          gateway_reference: payment.gateway_reference,
          amount: payment.amount,
          currency: payment.currency,
          approved_at: payment.approved_at
        }

        payload[:transactions] = payment.payment_transactions.order(created_at: :desc).map { |t| transaction_payload(t) } if include_history

        payload
      end

      def transaction_payload(transaction)
        {
          id: transaction.id,
          reference: transaction.reference,
          status: transaction.status,
          amount: transaction.amount,
          created_at: transaction.created_at
        }
      end

      def refund_payload(refund)
        {
          id: refund.id,
          payment_id: refund.payment_id,
          amount: refund.amount,
          status: refund.status,
          reason: refund.reason,
          created_at: refund.created_at
        }
      end
    end
  end
end
