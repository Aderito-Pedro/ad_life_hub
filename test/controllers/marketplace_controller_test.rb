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

  test "show returns a published product with its image url when attached" do
    @product.image.attach(io: File.open(Rails.root.join("test/fixtures/files/test_product_image.png")), filename: "product.png", content_type: "image/png")

    get api_v1_product_url(@product)

    assert_response :ok
    body = JSON.parse(response.body).fetch("product")
    assert_equal @product.id, body["id"]
    assert_not_nil body["image_url"]
  end

  test "show returns not found for an unpublished product" do
    unpublished = Product.create!(name: "Rascunho", slug: "rascunho", price: 1_000, category: @category, stock_quantity: 1, published: false)

    get api_v1_product_url(unpublished)

    assert_response :not_found
  end

  test "favorites index lists only the current user's favorites" do
    other_user = User.create!(full_name: "Outro Utilizador", email: "outro@example.com", password: "Secret123!", password_confirmation: "Secret123!")
    @user.favorites.create!(product: @product)
    other_user.favorites.create!(product: @product)

    get api_v1_favorites_url, headers: { "Authorization" => "Bearer #{@token}" }

    assert_response :ok
    favorites = JSON.parse(response.body).fetch("favorites")
    assert_equal 1, favorites.length
    assert_equal @user.id, favorites.first["user_id"]
  end

  test "destroy favorite removes it for its owner" do
    favorite = @user.favorites.create!(product: @product)

    delete api_v1_favorite_url(favorite), headers: { "Authorization" => "Bearer #{@token}" }

    assert_response :no_content
    assert_not Favorite.exists?(favorite.id)
  end

  test "destroy favorite does not allow removing another user's favorite" do
    other_user = User.create!(full_name: "Outro Utilizador", email: "outro2@example.com", password: "Secret123!", password_confirmation: "Secret123!")
    other_favorite = other_user.favorites.create!(product: @product)

    delete api_v1_favorite_url(other_favorite), headers: { "Authorization" => "Bearer #{@token}" }

    assert_response :not_found
    assert Favorite.exists?(other_favorite.id)
  end

  test "cart items index lists only the current user's items" do
    other_user = User.create!(full_name: "Outro Utilizador", email: "outro3@example.com", password: "Secret123!", password_confirmation: "Secret123!")
    @user.cart_items.create!(product: @product, quantity: 1)
    other_user.cart_items.create!(product: @product, quantity: 5)

    get api_v1_cart_items_url, headers: { "Authorization" => "Bearer #{@token}" }

    assert_response :ok
    items = JSON.parse(response.body).fetch("items")
    assert_equal 1, items.length
    assert_equal @user.id, items.first["user_id"]
  end

  test "update cart item changes the quantity for its owner" do
    item = @user.cart_items.create!(product: @product, quantity: 1)

    patch api_v1_cart_item_url(item), params: { quantity: 4 }, headers: { "Authorization" => "Bearer #{@token}" }

    assert_response :ok
    assert_equal 4, JSON.parse(response.body).dig("item", "quantity")
  end

  test "update cart item does not allow updating another user's item" do
    other_user = User.create!(full_name: "Outro Utilizador", email: "outro4@example.com", password: "Secret123!", password_confirmation: "Secret123!")
    other_item = other_user.cart_items.create!(product: @product, quantity: 1)

    patch api_v1_cart_item_url(other_item), params: { quantity: 9 }, headers: { "Authorization" => "Bearer #{@token}" }

    assert_response :not_found
    assert_equal 1, other_item.reload.quantity
  end

  test "destroy cart item removes it for its owner" do
    item = @user.cart_items.create!(product: @product, quantity: 1)

    delete api_v1_cart_item_url(item), headers: { "Authorization" => "Bearer #{@token}" }

    assert_response :no_content
    assert_not CartItem.exists?(item.id)
  end
end
