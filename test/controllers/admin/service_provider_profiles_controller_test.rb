require "test_helper"

module Admin
  class ServiceProviderProfilesControllerTest < ActionDispatch::IntegrationTest
    setup do
      @admin = User.create!(full_name: "Bruno Sacramento", email: "bruno.spp@example.com", password: "Secret123!", password_confirmation: "Secret123!", role: "admin")
      @admin_token = Auth::RefreshTokenService.issue(user: @admin)[:access_token]
      @applicant = User.create!(full_name: "Zé Prestador", email: "ze.spp@example.com", password: "Secret123!", password_confirmation: "Secret123!")
      @profile = ServiceProviderProfile.create!(user: @applicant, city: "Luanda", base_price: 5_000)
    end

    test "staff can list pending applications" do
      get api_v1_admin_service_provider_profiles_url, headers: { "Authorization" => "Bearer #{@admin_token}" }

      assert_response :ok
      assert_includes JSON.parse(response.body)["providers"].map { |p| p["id"] }, @profile.id
    end

    test "customers cannot list applications" do
      customer_token = Auth::RefreshTokenService.issue(user: @applicant)[:access_token]

      get api_v1_admin_service_provider_profiles_url, headers: { "Authorization" => "Bearer #{customer_token}" }

      assert_response :forbidden
    end

    test "staff can approve an application, promoting the user's role" do
      patch api_v1_admin_service_provider_profile_url(@profile), params: { status: "approved" }, headers: { "Authorization" => "Bearer #{@admin_token}" }

      assert_response :ok
      assert_equal "approved", JSON.parse(response.body).dig("provider", "status")
      assert @applicant.reload.service_provider?
      assert AuditLog.exists?(action: "admin.service_provider_approved", auditable_id: @profile.id)
    end

    test "staff can reject an application without changing the user's role" do
      patch api_v1_admin_service_provider_profile_url(@profile), params: { status: "rejected" }, headers: { "Authorization" => "Bearer #{@admin_token}" }

      assert_response :ok
      assert_equal "rejected", JSON.parse(response.body).dig("provider", "status")
      assert @applicant.reload.customer?
    end
  end
end
