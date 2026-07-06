require "test_helper"

module Admin
  class UsersControllerTest < ActionDispatch::IntegrationTest
    setup do
      @admin = User.create!(full_name: "Bruno Sacramento", email: "bruno.admin@example.com", password: "Secret123!", password_confirmation: "Secret123!", role: "admin")
      @admin_token = Auth::RefreshTokenService.issue(user: @admin)[:access_token]
      @operator = User.create!(full_name: "Olga Neto", email: "olga.operator@example.com", password: "Secret123!", password_confirmation: "Secret123!", role: "operator")
      @operator_token = Auth::RefreshTokenService.issue(user: @operator)[:access_token]
      @customer = User.create!(full_name: "Marta Dias", email: "marta.customer@example.com", password: "Secret123!", password_confirmation: "Secret123!")
      @customer_token = Auth::RefreshTokenService.issue(user: @customer)[:access_token]
    end

    test "staff can list users, filtered by role" do
      get api_v1_admin_users_url, params: { role: "customer" }, headers: { "Authorization" => "Bearer #{@admin_token}" }

      assert_response :success
      roles = JSON.parse(response.body)["users"].map { |u| u["role"] }
      assert_equal [ "customer" ], roles.uniq
    end

    test "customers cannot list users" do
      get api_v1_admin_users_url, headers: { "Authorization" => "Bearer #{@customer_token}" }

      assert_response :forbidden
    end

    test "admin can change another user's role and it is audited" do
      patch api_v1_admin_user_url(@customer), params: { role: "operator" }, headers: { "Authorization" => "Bearer #{@admin_token}" }

      assert_response :success
      assert_equal "operator", @customer.reload.role
      assert AuditLog.exists?(action: "admin.user_role_changed", user_id: @admin.id, auditable_id: @customer.id)
    end

    test "operator cannot change roles" do
      patch api_v1_admin_user_url(@customer), params: { role: "operator" }, headers: { "Authorization" => "Bearer #{@operator_token}" }

      assert_response :forbidden
      assert_equal "customer", @customer.reload.role
    end

    test "admin cannot change their own role" do
      patch api_v1_admin_user_url(@admin), params: { role: "customer" }, headers: { "Authorization" => "Bearer #{@admin_token}" }

      assert_response :forbidden
      assert_equal "admin", @admin.reload.role
    end

    test "operator can suspend a customer account" do
      patch api_v1_admin_user_url(@customer), params: { status: "suspended" }, headers: { "Authorization" => "Bearer #{@operator_token}" }

      assert_response :success
      assert_equal "suspended", @customer.reload.status
      assert AuditLog.exists?(action: "admin.user_status_changed", user_id: @operator.id)
    end

    test "rejects an invalid role value" do
      patch api_v1_admin_user_url(@customer), params: { role: "superadmin" }, headers: { "Authorization" => "Bearer #{@admin_token}" }

      assert_response :unprocessable_entity
    end
  end
end
