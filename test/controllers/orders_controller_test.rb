require "test_helper"

class OrdersControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(full_name: "Nuno Costa", email: "nuno@example.com", password: "Secret123!", password_confirmation: "Secret123!")
    @token = Auth::TokenService.encode(@user)
    @category = Category.create!(name: "Casa", slug: "casa", description: "Produtos domésticos")
    @product = Product.create!(name: "Lâmpada LED", slug: "lampada-led", description: "Luz eficiente", price: 15_000, category: @category, stock_quantity: 10, published: true, active: true)
    @cart_item = CartItem.create!(user: @user, product: @product, quantity: 2)
  end

  test "create order from cart items" do
    post api_v1_orders_url, headers: { "Authorization" => "Bearer #{@token}" }

    assert_response :created
    assert_equal 1, JSON.parse(response.body).dig("order", "items").count
  end
end
