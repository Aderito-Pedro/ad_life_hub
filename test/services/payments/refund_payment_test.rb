require "test_helper"

module Payments
  class RefundPaymentTest < ActiveSupport::TestCase
    setup do
      @staff = User.create!(full_name: "Bruno Sacramento", email: "bruno.refund@example.com", password: "Secret123!", password_confirmation: "Secret123!", role: "admin")
      @customer = User.create!(full_name: "Marta Dias", email: "marta.refund@example.com", password: "Secret123!", password_confirmation: "Secret123!")
      @order = @customer.orders.create!(status: "pending", payment_status: "unpaid", total_amount: 15_000, delivery_fee: 1_500, delivery_address: "Rua Teste 123")

      gateway = Gateways::MockGateway.new
      initiation = InitiatePayment.call(payable: @order, gateway: gateway)
      body, signature = gateway.sign(reference: initiation[:transaction].reference, status: "approved")
      ConfirmPayment.call(provider: "mock_gateway", raw_body: body, signature: signature)

      @payment = @order.reload.payment
    end

    test "creates a refund and marks the payment and order as refunded" do
      refund = RefundPayment.call(payment: @payment, processed_by: @staff, reason: "cliente cancelou")

      assert_equal "completed", refund.status
      assert_equal @payment.amount, refund.amount
      assert_equal "refunded", @payment.reload.status
      assert @order.reload.payment_refunded?
    end

    test "raises when the payment is not approved" do
      @payment.update!(status: "pending")

      assert_raises(RefundPayment::NotRefundableError) do
        RefundPayment.call(payment: @payment, processed_by: @staff)
      end
    end

    test "raises when the payment has already been refunded" do
      RefundPayment.call(payment: @payment, processed_by: @staff)

      assert_raises(RefundPayment::NotRefundableError) do
        RefundPayment.call(payment: @payment.reload, processed_by: @staff)
      end
    end

    test "raises when the approval is older than 30 days" do
      @payment.update!(approved_at: 31.days.ago)

      assert_raises(RefundPayment::NotRefundableError) do
        RefundPayment.call(payment: @payment, processed_by: @staff)
      end
    end
  end
end
