require "test_helper"

class CartItemTest < ActiveSupport::TestCase
  test "invalid when the user already has the same product in the cart" do
    duplicate = CartItem.new(user: users(:one), product: products(:one), quantity: 1)
    assert_not duplicate.valid?
    assert_includes duplicate.errors[:user_id], "has already been taken"
  end

  test "invalid with a zero or negative quantity" do
    item = CartItem.new(user: users(:two), product: products(:one), quantity: 0)
    assert_not item.valid?
    assert_includes item.errors.attribute_names, :quantity
  end
end
