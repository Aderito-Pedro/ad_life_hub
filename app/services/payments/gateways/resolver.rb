module Payments
  module Gateways
    class Resolver
      REGISTRY = {
        "mock_gateway" => -> { MockGateway.new }
      }.freeze

      def self.default
        resolve(ENV.fetch("PAYMENT_GATEWAY_PROVIDER", "mock_gateway"))
      end

      def self.resolve(provider)
        factory = REGISTRY[provider.to_s]
        raise UnknownProviderError, "Gateway de pagamento desconhecido: #{provider}" unless factory

        factory.call
      end
    end
  end
end
