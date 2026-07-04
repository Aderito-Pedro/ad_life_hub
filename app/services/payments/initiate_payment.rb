module Payments
  class InitiatePayment
    class PaymentInProgressError < StandardError; end

    def self.call(order:, gateway: Gateways::Resolver.default)
      new(order: order, gateway: gateway).call
    end

    def initialize(order:, gateway:)
      @order = order
      @gateway = gateway
    end

    def call
      payment = order.payment || order.build_payment
      guard_retry!(payment)

      reference = "PAY-#{order.id}-#{SecureRandom.hex(4)}"
      amount = order.total_amount
      result = gateway.initiate(reference: reference, amount: amount, currency: "AOA", metadata: { order_id: order.id })

      transaction = nil
      ActiveRecord::Base.transaction do
        payment.assign_attributes(
          provider: gateway.name,
          status: "pending",
          gateway_reference: result[:reference],
          amount: amount,
          currency: "AOA"
        )
        payment.save!

        transaction = payment.payment_transactions.create!(
          provider: gateway.name,
          reference: result[:reference],
          status: "pending",
          amount: amount,
          currency: "AOA",
          raw_response: result.stringify_keys
        )
      end

      { payment: payment, transaction: transaction, redirect_url: result[:redirect_url] }
    end

    private

    attr_reader :order, :gateway

    # RN04: uma tentativa falhada pode ser repetida; RN08: uma tentativa em
    # curso (pending) não pode ser duplicada; um pagamento aprovado ou
    # reembolsado nunca é reiniciado.
    def guard_retry!(payment)
      return unless payment.persisted?

      unless payment.retryable?
        raise PaymentInProgressError, "Este pedido já tem um pagamento aprovado ou reembolsado"
      end

      if payment.pending? && payment.payment_transactions.pending.exists?
        raise PaymentInProgressError, "Já existe um pagamento em curso para este pedido"
      end
    end
  end
end
