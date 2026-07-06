require "test_helper"

module Admin
  class DashboardControllerTest < ActionDispatch::IntegrationTest
    setup do
      @admin = User.create!(full_name: "Bruno Sacramento", email: "bruno.dash@example.com", password: "Secret123!", password_confirmation: "Secret123!", role: "admin")
      @admin_token = Auth::RefreshTokenService.issue(user: @admin)[:access_token]
      @customer = User.create!(full_name: "Marta Dias", email: "marta.dash@example.com", password: "Secret123!", password_confirmation: "Secret123!")
      @customer_token = Auth::RefreshTokenService.issue(user: @customer)[:access_token]
    end

    test "staff sees dashboard aggregates" do
      get api_v1_admin_dashboard_url, headers: { "Authorization" => "Bearer #{@admin_token}" }

      assert_response :success
      body = JSON.parse(response.body)
      assert body.dig("users", "total") >= 2
      assert body["orders"].key?("by_status")
      assert body["payments"].key?("approved_total")
    end

    test "customers cannot see the dashboard" do
      get api_v1_admin_dashboard_url, headers: { "Authorization" => "Bearer #{@customer_token}" }

      assert_response :forbidden
    end
  end
end
