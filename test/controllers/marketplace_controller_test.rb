require "test_helper"

class MarketplaceControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(full_name: "Lina Costa", email: "lina@example.com", password: "Secret123!", password_confirmation: "Secret123!")
    @token = Auth::RefreshTokenService.issue(user: @user)[:access_token]
    @category = Category.create!(name: "Tecnologia", slug: "tecnologia", description: "Produtos digitais")
    @product = Product.create!(name: "Smartphone X", slug: "smartphone-x", description: "Modelo básico", price: 250_000, category: @category, stock_quantity: 15, published: true, active: true)
  end

  test "index returns categories without authentication" do
    get api_v1_categories_url

    assert_response :ok
    assert_includes JSON.parse(response.body).dig("categories").map { |c| c["slug"] }, @category.slug
  end

  test "index returns published products filtered by category, with pagination metadata" do
    get api_v1_products_url, params: { category_id: @category.id }

    assert_response :ok
    body = JSON.parse(response.body)
    assert_equal 1, body["products"].count
    assert_equal 1, body.dig("meta", "count")
  end

  test "index supports searching products by name" do
    Product.create!(name: "Cadeira Gamer", slug: "cadeira-gamer", price: 90_000, category: @category, stock_quantity: 3, published: true, active: true)

    get api_v1_products_url, params: { q: "smartphone" }

    assert_response :ok
    names = JSON.parse(response.body)["products"].map { |p| p["name"] }
    assert_equal [ "Smartphone X" ], names
  end

  test "create favorite stores a user product preference" do
    post api_v1_favorites_url, params: { product_id: @product.id }, headers: { "Authorization" => "Bearer #{@token}" }

    assert_response :created
    assert_equal @product.id, JSON.parse(response.body).dig("favorite", "product_id")
  end

  test "rejects a duplicate favorite instead of returning a fake success" do
    post api_v1_favorites_url, params: { product_id: @product.id }, headers: { "Authorization" => "Bearer #{@token}" }
    assert_response :created

    post api_v1_favorites_url, params: { product_id: @product.id }, headers: { "Authorization" => "Bearer #{@token}" }

    assert_response :unprocessable_entity
    assert_equal 1, @user.favorites.where(product_id: @product.id).count
  end

  test "create cart item adds a product to the cart" do
    post api_v1_cart_items_url, params: { product_id: @product.id, quantity: 2 }, headers: { "Authorization" => "Bearer #{@token}" }

    assert_response :created
    assert_equal 2, JSON.parse(response.body).dig("item", "quantity")
  end
end
