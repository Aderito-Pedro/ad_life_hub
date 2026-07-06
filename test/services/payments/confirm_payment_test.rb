require "test_helper"

module Payments
  class ConfirmPaymentTest < ActiveSupport::TestCase
    setup do
      @gateway = Gateways::MockGateway.new
      @user = User.create!(full_name: "Marta Dias", email: "marta.confirm@example.com", password: "Secret123!", password_confirmation: "Secret123!")
      @order = @user.orders.create!(status: "pending", payment_status: "unpaid", total_amount: 15_000, delivery_fee: 1_500, delivery_address: "Rua Teste 123")
      @initiation = InitiatePayment.call(payable: @order, gateway: @gateway)
      @reference = @initiation[:transaction].reference
    end

    test "approves the transaction and payment, and marks the order as paid" do
      body, signature = @gateway.sign(reference: @reference, status: "approved")

      transaction = ConfirmPayment.call(provider: "mock_gateway", raw_body: body, signature: signature)

      assert_equal "approved", transaction.reload.status
      assert_equal "approved", transaction.payment.reload.status
      assert transaction.payment.approved_at.present?
      assert @order.reload.paid?
      assert @order.payment_paid?
    end

    test "marks the transaction and payment as failed without touching the order" do
      body, signature = @gateway.sign(reference: @reference, status: "failed", failure_reason: "insufficient_funds")

      transaction = ConfirmPayment.call(provider: "mock_gateway", raw_body: body, signature: signature)

      assert_equal "failed", transaction.reload.status
      assert_equal "failed", transaction.payment.reload.status
      assert @order.reload.pending?
      assert @order.payment_unpaid?
    end

    test "is idempotent when the same terminal webhook is delivered twice" do
      body, signature = @gateway.sign(reference: @reference, status: "approved")

      ConfirmPayment.call(provider: "mock_gateway", raw_body: body, signature: signature)

      assert_nothing_raised do
        ConfirmPayment.call(provider: "mock_gateway", raw_body: body, signature: signature)
      end
      assert_equal "approved", PaymentTransaction.find_by(reference: @reference).status
    end

    test "raises on an invalid signature and never changes state" do
      body = { reference: @reference, status: "approved" }.to_json

      assert_raises(Gateways::Base::InvalidWebhookSignatureError) do
        ConfirmPayment.call(provider: "mock_gateway", raw_body: body, signature: "not-the-right-signature")
      end
      assert_equal "pending", PaymentTransaction.find_by(reference: @reference).status
    end

    test "raises for an unknown transaction reference" do
      body, signature = @gateway.sign(reference: "unknown-reference", status: "approved")

      assert_raises(ConfirmPayment::InvalidTransactionError) do
        ConfirmPayment.call(provider: "mock_gateway", raw_body: body, signature: signature)
      end
    end
  end
end
