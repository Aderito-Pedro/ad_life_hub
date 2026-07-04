module Payments
  module Gateways
    # Gateway determinístico usado enquanto não há credenciais de um
    # processador real (ex: Multicaixa Express/EMIS). Simula o fluxo
    # assíncrono real: `initiate` devolve sempre "pending" + um URL de
    # redireccionamento; a aprovação/falha chega depois via webhook assinado,
    # tal como um gateway real notificaria a API.
    class MockGateway < Base
      def name
        "mock_gateway"
      end

      def initiate(reference:, amount:, currency:, metadata: {})
        {
          reference: reference,
          redirect_url: "https://mock-gateway.lifehub.test/checkout/#{reference}",
          status: "pending"
        }
      end

      def refund(reference:, amount:)
        {
          reference: "RFD-#{reference}",
          status: "completed"
        }
      end

      def verify_webhook!(raw_body:, signature:)
        expected = signature_for(raw_body)
        unless signature.present? && ActiveSupport::SecurityUtils.secure_compare(expected, signature.to_s)
          raise Base::InvalidWebhookSignatureError, "Assinatura de webhook inválida"
        end

        JSON.parse(raw_body)
      rescue JSON::ParserError
        raise Base::InvalidWebhookSignatureError, "Payload de webhook inválido"
      end

      # Usado por testes/ferramentas internas para simular uma notificação
      # assinada do gateway, tal como aconteceria em produção.
      def sign(payload)
        raw_body = payload.to_json
        [ raw_body, signature_for(raw_body) ]
      end

      private

      def signature_for(raw_body)
        OpenSSL::HMAC.hexdigest("SHA256", webhook_secret, raw_body)
      end

      # Segredo dedicado à verificação de webhooks, derivado do
      # secret_key_base quando não configurado explicitamente (mesmo padrão
      # usado em Auth::TokenService).
      def webhook_secret
        Rails.application.credentials.dig(:payments, :webhook_secret) ||
          ENV["PAYMENTS_WEBHOOK_SECRET"] ||
          OpenSSL::HMAC.hexdigest("SHA256", Rails.application.secret_key_base, "lifehub-payments-webhook-v1")
      end
    end
  end
end
