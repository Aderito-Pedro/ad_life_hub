module Payments
  module Gateways
    # Interface comum a qualquer gateway de pagamento. Uma integração real
    # (ex: Multicaixa Express/EMIS) implementa esta interface sem exigir
    # alterações nos serviços que a consomem (InitiatePayment/ConfirmPayment/
    # RefundPayment).
    class Base
      class InvalidWebhookSignatureError < StandardError; end

      def name
        raise NotImplementedError
      end

      # Deve devolver um hash com :reference, :redirect_url, :status
      def initiate(reference:, amount:, currency:, metadata: {})
        raise NotImplementedError
      end

      # Deve devolver um hash com :status, :reference
      def refund(reference:, amount:)
        raise NotImplementedError
      end

      # Deve validar a assinatura do callback e devolver o payload decodificado,
      # ou levantar InvalidWebhookSignatureError.
      def verify_webhook!(raw_body:, signature:)
        raise NotImplementedError
      end
    end
  end
end
