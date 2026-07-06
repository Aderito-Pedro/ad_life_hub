module Payments
  class InitiatePayment
    class PaymentInProgressError < StandardError; end

    def self.call(payable:, gateway: Gateways::Resolver.default)
      new(payable: payable, gateway: gateway).call
    end

    def initialize(payable:, gateway:)
      @payable = payable
      @gateway = gateway
    end

    def call
      payment = payable.payment || payable.build_payment
      guard_retry!(payment)

      reference = "PAY-#{payable.class.name.upcase}-#{payable.id}-#{SecureRandom.hex(4)}"
      amount = payable.payment_amount
      result = gateway.initiate(
        reference: reference,
        amount: amount,
        currency: "AOA",
        metadata: { payable_type: payable.class.name, payable_id: payable.id }
      )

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

    attr_reader :payable, :gateway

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
