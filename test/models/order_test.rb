require "test_helper"

class OrderTest < ActiveSupport::TestCase
  test "defaults status to pending and payment_status to unpaid" do
    order = Order.create!(user: users(:one), total_amount: 100)

    assert order.pending?
    assert order.payment_unpaid?
  end

  test "invalid with a negative total_amount" do
    order = Order.new(user: users(:one), total_amount: -1)
    assert_not order.valid?
    assert_includes order.errors.attribute_names, :total_amount
  end

  test "has_one payment" do
    order = orders(:one)
    assert_respond_to order, :payment
  end

  test "has_one delivery" do
    order = orders(:one)
    assert_equal deliveries(:one), order.delivery
  end

  test "destroying an order destroys its order_items, delivery and payment" do
    order = orders(:one)
    order_item_id = order_items(:one).id

    order.destroy!

    assert_nil OrderItem.find_by(id: order_item_id)
    assert_nil Delivery.find_by(order_id: order.id)
    assert_nil Payment.find_by(payable_type: "Order", payable_id: order.id)
  end
end
