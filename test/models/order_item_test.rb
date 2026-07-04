require "test_helper"

class OrderItemTest < ActiveSupport::TestCase
  test "invalid with a zero or negative quantity" do
    item = OrderItem.new(order: orders(:one), product: products(:one), quantity: 0, unit_price: 10, subtotal: 0)
    assert_not item.valid?
    assert_includes item.errors.attribute_names, :quantity
  end

  test "invalid with a negative unit_price" do
    item = OrderItem.new(order: orders(:one), product: products(:one), quantity: 1, unit_price: -1, subtotal: -1)
    assert_not item.valid?
    assert_includes item.errors.attribute_names, :unit_price
  end
end
