require "test_helper"

module Payments
  class InitiatePaymentTest < ActiveSupport::TestCase
    setup do
      @user = User.create!(full_name: "Marta Dias", email: "marta.initiate@example.com", password: "Secret123!", password_confirmation: "Secret123!")
      @order = @user.orders.create!(status: "pending", payment_status: "unpaid", total_amount: 15_000, delivery_fee: 1_500, delivery_address: "Rua Teste 123")
    end

    test "creates a pending payment and a first transaction" do
      result = InitiatePayment.call(payable: @order)

      assert result[:payment].persisted?
      assert_equal "pending", result[:payment].status
      assert_equal 15_000.0, result[:payment].amount.to_f
      assert_equal 1, result[:payment].payment_transactions.count
      assert result[:redirect_url].present?
    end

    test "raises when a transaction is already in progress" do
      InitiatePayment.call(payable: @order)

      assert_raises(InitiatePayment::PaymentInProgressError) do
        InitiatePayment.call(payable: @order)
      end
    end

    test "allows a new attempt after the previous one failed" do
      first = InitiatePayment.call(payable: @order)
      first[:transaction].update!(status: "failed")
      first[:payment].update!(status: "failed")

      second = InitiatePayment.call(payable: @order)

      assert_equal "pending", second[:payment].reload.status
      assert_equal 2, second[:payment].payment_transactions.count
    end

    test "raises when the payment is already approved" do
      result = InitiatePayment.call(payable: @order)
      result[:payment].update!(status: "approved", approved_at: Time.current)

      assert_raises(InitiatePayment::PaymentInProgressError) do
        InitiatePayment.call(payable: @order)
      end
    end
  end
end
