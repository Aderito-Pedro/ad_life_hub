module Payments
  class ConfirmPayment
    class InvalidTransactionError < StandardError; end

    TERMINAL_STATUSES = %w[approved failed].freeze

    def self.call(provider:, raw_body:, signature:)
      gateway = Gateways::Resolver.resolve(provider)
      new(raw_body: raw_body, signature: signature, gateway: gateway).call
    end

    def initialize(raw_body:, signature:, gateway:)
      @raw_body = raw_body
      @signature = signature
      @gateway = gateway
    end

    def call
      payload = gateway.verify_webhook!(raw_body: raw_body, signature: signature)
      reference = payload["reference"].to_s
      new_status = payload["status"].to_s

      unless TERMINAL_STATUSES.include?(new_status)
        raise InvalidTransactionError, "Estado de pagamento inválido: #{new_status}"
      end

      transaction = PaymentTransaction.find_by(provider: gateway.name, reference: reference)
      raise InvalidTransactionError, "Transação não encontrada" unless transaction

      # Idempotência: um webhook repetido com o mesmo resultado final não repete efeitos.
      return transaction unless transaction.pending?

      ActiveRecord::Base.transaction do
        transaction.update!(status: new_status, raw_response: payload, failure_reason: payload["failure_reason"])
        apply_to_payment!(transaction, new_status)
      end

      transaction
    end

    private

    attr_reader :raw_body, :signature, :gateway

    def apply_to_payment!(transaction, new_status)
      payment = transaction.payment.lock!
      order = payment.order.lock!

      if new_status == "approved"
        payment.update!(status: "approved", approved_at: Time.current, gateway_reference: transaction.reference)
        order.update!(payment_status: "paid", status: (order.pending? ? "paid" : order.status))
      else
        payment.update!(status: "failed")
      end
    end
  end
end
