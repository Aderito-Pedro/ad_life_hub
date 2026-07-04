require "test_helper"

class PaymentTransactionTest < ActiveSupport::TestCase
  test "valid with required attributes" do
    transaction = PaymentTransaction.new(
      payment: payments(:one),
      provider: "mock_gateway",
      reference: "PAY-UNIQUE-REF",
      status: "pending",
      amount: 10,
      currency: "AOA"
    )

    assert transaction.valid?
  end

  test "invalid with a duplicate reference for the same provider" do
    existing = PaymentTransaction.create!(
      payment: payments(:one),
      provider: "mock_gateway",
      reference: "PAY-DUP-REF",
      status: "pending",
      amount: 10,
      currency: "AOA"
    )

    duplicate = PaymentTransaction.new(
      payment: payments(:two),
      provider: "mock_gateway",
      reference: existing.reference,
      status: "pending",
      amount: 10,
      currency: "AOA"
    )

    assert_not duplicate.valid?
    assert_includes duplicate.errors[:reference], "has already been taken"
  end
end
