require "test_helper"

class OrdersControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(full_name: "Nuno Costa", email: "nuno@example.com", password: "Secret123!", password_confirmation: "Secret123!")
    @token = Auth::RefreshTokenService.issue(user: @user)[:access_token]
    @category = Category.create!(name: "Casa", slug: "casa", description: "Produtos domésticos")
    @product = Product.create!(name: "Lâmpada LED", slug: "lampada-led", description: "Luz eficiente", price: 15_000, category: @category, stock_quantity: 10, published: true, active: true)
    @cart_item = CartItem.create!(user: @user, product: @product, quantity: 2)
  end

  test "create order from cart items and decrements stock" do
    post api_v1_orders_url, headers: { "Authorization" => "Bearer #{@token}" }

    assert_response :created
    body = JSON.parse(response.body)
    assert_equal 1, body.dig("order", "items").count
    assert_equal 8, @product.reload.stock_quantity
    assert_equal 0, @user.cart_items.count
  end

  test "create rejects an empty cart" do
    @cart_item.destroy!

    post api_v1_orders_url, headers: { "Authorization" => "Bearer #{@token}" }

    assert_response :unprocessable_entity
    assert_equal "O carrinho está vazio", JSON.parse(response.body)["error"]
  end

  test "create rejects when stock is insufficient" do
    @product.update!(stock_quantity: 1)

    post api_v1_orders_url, headers: { "Authorization" => "Bearer #{@token}" }

    assert_response :unprocessable_entity
    assert_equal 1, @product.reload.stock_quantity
  end

  test "index only returns the current user's orders" do
    post api_v1_orders_url, headers: { "Authorization" => "Bearer #{@token}" }

    other_user = User.create!(full_name: "Outra Pessoa", email: "outra@example.com", password: "Secret123!", password_confirmation: "Secret123!")
    other_token = Auth::RefreshTokenService.issue(user: other_user)[:access_token]

    get api_v1_orders_url, headers: { "Authorization" => "Bearer #{other_token}" }

    assert_response :ok
    assert_equal 0, JSON.parse(response.body)["orders"].count
  end

  test "index returns every order for staff roles" do
    post api_v1_orders_url, headers: { "Authorization" => "Bearer #{@token}" }

    admin = User.create!(full_name: "Admin User", email: "admin@example.com", password: "Secret123!", password_confirmation: "Secret123!", role: "admin")
    admin_token = Auth::RefreshTokenService.issue(user: admin)[:access_token]

    get api_v1_orders_url, headers: { "Authorization" => "Bearer #{admin_token}" }

    assert_response :ok
    assert_equal Order.count, JSON.parse(response.body)["orders"].count
  end

  test "show forbids access to another customer's order" do
    post api_v1_orders_url, headers: { "Authorization" => "Bearer #{@token}" }
    order = @user.orders.last

    other_user = User.create!(full_name: "Outra Pessoa", email: "outra@example.com", password: "Secret123!", password_confirmation: "Secret123!")
    other_token = Auth::RefreshTokenService.issue(user: other_user)[:access_token]

    get api_v1_order_url(order), headers: { "Authorization" => "Bearer #{other_token}" }

    assert_response :forbidden
  end
end
