require "test_helper"

class PaymentsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(full_name: "Marta Dias", email: "marta@example.com", password: "Secret123!", password_confirmation: "Secret123!")
    @token = Auth::TokenService.encode(@user)
    @category = Category.create!(name: "Casa", slug: "casa", description: "Produtos domésticos")
    @product = Product.create!(name: "Mesa", slug: "mesa", description: "Mesa de jantar", price: 30_000, category: @category, stock_quantity: 10, published: true, active: true)
    @order = @user.orders.create!(status: "pending", payment_status: "unpaid", total_amount: 30_000, delivery_fee: 1500, delivery_address: "Rua Teste 123")
    @order.order_items.create!(product: @product, quantity: 1, unit_price: 30_000, subtotal: 30_000)
  end

  test "creates a payment for a pending order" do
    post api_v1_order_payments_url(@order), headers: { "Authorization" => "Bearer #{@token}" }

    assert_response :created
    assert_equal "pending", JSON.parse(response.body).dig("payment", "status")
  end
end
