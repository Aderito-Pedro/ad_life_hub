require "test_helper"

module Admin
  class ProductsControllerTest < ActionDispatch::IntegrationTest
    setup do
      @admin = User.create!(full_name: "Bruno Sacramento", email: "bruno.prod@example.com", password: "Secret123!", password_confirmation: "Secret123!", role: "admin")
      @admin_token = Auth::RefreshTokenService.issue(user: @admin)[:access_token]
      @customer = User.create!(full_name: "Marta Dias", email: "marta.prod@example.com", password: "Secret123!", password_confirmation: "Secret123!")
      @customer_token = Auth::RefreshTokenService.issue(user: @customer)[:access_token]
      @category = Category.create!(name: "Casa", slug: "casa")
    end

    test "staff can create a product and it is audited" do
      post api_v1_admin_products_url, params: {
        product: { name: "Cadeira", price: 15_000, category_id: @category.id, stock_quantity: 5 }
      }, headers: { "Authorization" => "Bearer #{@admin_token}" }

      assert_response :created
      product = Product.find_by(name: "Cadeira")
      assert product.present?
      assert AuditLog.exists?(action: "admin.product_created", auditable_id: product.id)
    end

    test "staff can view a single product" do
      product = Product.create!(name: "Mesa", slug: "mesa", price: 30_000, category: @category, stock_quantity: 2, published: false, active: true)

      get api_v1_admin_product_url(product), headers: { "Authorization" => "Bearer #{@admin_token}" }

      assert_response :success
      assert_equal "Mesa", JSON.parse(response.body).dig("product", "name")
    end

    test "staff can update a product, including unpublished/inactive ones" do
      product = Product.create!(name: "Mesa", slug: "mesa", price: 30_000, category: @category, stock_quantity: 2, published: false, active: true)

      patch api_v1_admin_product_url(product), params: { product: { published: true, stock_quantity: 10 } }, headers: { "Authorization" => "Bearer #{@admin_token}" }

      assert_response :success
      product.reload
      assert product.published
      assert_equal 10, product.stock_quantity
    end

    test "customers cannot manage products" do
      post api_v1_admin_products_url, params: { product: { name: "Cadeira", price: 15_000, category_id: @category.id } }, headers: { "Authorization" => "Bearer #{@customer_token}" }

      assert_response :forbidden
    end
  end
end
