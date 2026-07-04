module Payments
  class RefundPayment
    class NotRefundableError < StandardError; end

    def self.call(payment:, processed_by:, reason: nil)
      gateway = Gateways::Resolver.resolve(payment.provider)
      new(payment: payment, processed_by: processed_by, reason: reason, gateway: gateway).call
    end

    def initialize(payment:, processed_by:, reason:, gateway:)
      @payment = payment
      @processed_by = processed_by
      @reason = reason
      @gateway = gateway
    end

    def call
      raise NotRefundableError, "Este pagamento não pode ser reembolsado" unless payment.refundable?

      result = gateway.refund(reference: payment.gateway_reference, amount: payment.amount)

      refund = nil
      ActiveRecord::Base.transaction do
        refund = payment.create_refund!(
          amount: payment.amount,
          reason: reason,
          status: result[:status] || "completed",
          processed_by: processed_by,
          gateway_reference: result[:reference]
        )
        payment.update!(status: "refunded")
        payment.order.update!(payment_status: "refunded")
      end

      refund
    end

    private

    attr_reader :payment, :processed_by, :reason, :gateway
  end
end
