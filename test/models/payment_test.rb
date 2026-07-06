require "test_helper"

class PaymentTest < ActiveSupport::TestCase
  test "defaults provider, status, currency and amount from the order" do
    order = Order.create!(user: users(:one), total_amount: 42.5)
    payment = order.build_payment
    payment.valid?

    assert_equal "gateway", payment.provider
    assert_equal "pending", payment.status
    assert_equal "AOA", payment.currency
    assert_equal 42.5, payment.amount
  end

  test "invalid with a duplicate payable" do
    order = orders(:one)
    duplicate = Payment.new(payable: order, provider: "gateway", currency: "AOA", status: "pending", amount: 10)

    assert_not duplicate.valid?
    assert_includes duplicate.errors[:payable_id], "has already been taken"
  end

  test "invalid with a negative amount" do
    payment = Payment.new(payable: orders(:two), amount: -1, currency: "AOA", status: "pending", provider: "gateway")
    assert_not payment.valid?
    assert_includes payment.errors.attribute_names, :amount
  end

  test "pending and failed payments are retryable, approved and refunded are not" do
    payment = payments(:one)

    payment.status = "pending"
    assert payment.retryable?

    payment.status = "failed"
    assert payment.retryable?

    payment.status = "approved"
    assert_not payment.retryable?

    payment.status = "refunded"
    assert_not payment.retryable?
  end

  test "only approved payments within 30 days without an existing refund are refundable" do
    payment = payments(:two)
    payment.status = "approved"
    payment.approved_at = 1.day.ago
    assert payment.refundable?

    payment.approved_at = 31.days.ago
    assert_not payment.refundable?

    payment.approved_at = 1.day.ago
    payment.status = "pending"
    assert_not payment.refundable?
  end
end
