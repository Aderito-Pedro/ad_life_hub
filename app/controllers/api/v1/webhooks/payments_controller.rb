module Api
  module V1
    module Webhooks
      # Endpoint público chamado pelo gateway de pagamento para confirmar
      # aprovação/falha de uma transação. Não usa Authenticable — a
      # segurança vem da assinatura HMAC verificada em
      # Payments::Gateways::MockGateway#verify_webhook!. Nunca deve mudar
      # estado sem uma assinatura válida (RN07).
      class PaymentsController < ApplicationController
        def create
          transaction = Payments::ConfirmPayment.call(
            provider: params[:provider],
            raw_body: request.raw_post,
            signature: request.headers["X-Payment-Signature"]
          )

          Audit::RecordEvent.call(
            action: "payments.#{transaction.status}",
            user: transaction.payment.payable.billing_user,
            auditable: transaction.payment,
            metadata: { reference: transaction.reference },
            request: request
          )

          head :ok
        rescue Payments::Gateways::Base::InvalidWebhookSignatureError => e
          Rails.logger.warn("[Payments::Webhook] assinatura inválida (provider=#{params[:provider]}): #{e.message}")
          render json: { error: "Assinatura inválida" }, status: :unauthorized
        rescue Payments::Gateways::UnknownProviderError
          render json: { error: "Gateway desconhecido" }, status: :not_found
        rescue Payments::ConfirmPayment::InvalidTransactionError => e
          render json: { error: e.message }, status: :unprocessable_entity
        end
      end
    end
  end
end
