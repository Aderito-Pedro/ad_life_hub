module Payments
  class GatewayClient
    class << self
      def create_payment(order:, amount:, currency: "AOA")
        reference = "PAY-#{order.id}-#{SecureRandom.hex(4)}"

        {
          provider: provider_name,
          reference: reference,
          amount: amount,
          currency: currency,
          status: "pending",
          redirect_url: "https://example.com/payments/#{reference}"
        }
      end

      private

      def provider_name
        ENV.fetch("PAYMENT_GATEWAY_PROVIDER", "mock_gateway")
      end
    end
  end
end
