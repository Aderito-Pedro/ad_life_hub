require "test_helper"

class DeliveryTest < ActiveSupport::TestCase
  test "invalid without a tracking_code" do
    delivery = Delivery.new(order: orders(:two), status: "pending", tracking_code: nil)
    assert_not delivery.valid?
    assert_includes delivery.errors[:tracking_code], "can't be blank"
  end

  test "invalid with a duplicate tracking_code" do
    duplicate = Delivery.new(order: orders(:two), status: "pending", tracking_code: deliveries(:one).tracking_code)
    assert_not duplicate.valid?
    assert_includes duplicate.errors[:tracking_code], "has already been taken"
  end
end
