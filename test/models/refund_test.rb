require "test_helper"

class RefundTest < ActiveSupport::TestCase
  test "invalid when amount does not match the payment amount" do
    payment = payments(:two)

    refund = Refund.new(payment: payment, processed_by: users(:two), amount: payment.amount + 1, status: "completed")

    assert_not refund.valid?
    assert_includes refund.errors[:amount], "deve ser igual ao valor pago"
  end

  test "valid when amount matches the payment amount" do
    payment = payments(:two)

    refund = Refund.new(payment: payment, processed_by: users(:two), amount: payment.amount, status: "completed")

    assert refund.valid?
  end
end
