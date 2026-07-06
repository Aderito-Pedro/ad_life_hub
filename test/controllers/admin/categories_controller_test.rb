require "test_helper"

module Admin
  class CategoriesControllerTest < ActionDispatch::IntegrationTest
    setup do
      @admin = User.create!(full_name: "Bruno Sacramento", email: "bruno.cat@example.com", password: "Secret123!", password_confirmation: "Secret123!", role: "admin")
      @admin_token = Auth::RefreshTokenService.issue(user: @admin)[:access_token]
      @customer = User.create!(full_name: "Marta Dias", email: "marta.cat@example.com", password: "Secret123!", password_confirmation: "Secret123!")
      @customer_token = Auth::RefreshTokenService.issue(user: @customer)[:access_token]
    end

    test "staff can create a category and it is audited" do
      post api_v1_admin_categories_url, params: { category: { name: "Jardinagem" } }, headers: { "Authorization" => "Bearer #{@admin_token}" }

      assert_response :created
      category = Category.find_by(name: "Jardinagem")
      assert category.present?
      assert_equal "jardinagem", category.slug
      assert AuditLog.exists?(action: "admin.category_created", auditable_id: category.id)
    end

    test "staff can view a single category" do
      category = Category.create!(name: "Casa", slug: "casa")

      get api_v1_admin_category_url(category), headers: { "Authorization" => "Bearer #{@admin_token}" }

      assert_response :success
      assert_equal "Casa", JSON.parse(response.body).dig("category", "name")
    end

    test "staff can update a category" do
      category = Category.create!(name: "Casa", slug: "casa")

      patch api_v1_admin_category_url(category), params: { category: { active: false } }, headers: { "Authorization" => "Bearer #{@admin_token}" }

      assert_response :success
      assert_not category.reload.active
    end

    test "customers cannot manage categories" do
      post api_v1_admin_categories_url, params: { category: { name: "Jardinagem" } }, headers: { "Authorization" => "Bearer #{@customer_token}" }

      assert_response :forbidden
    end
  end
end
