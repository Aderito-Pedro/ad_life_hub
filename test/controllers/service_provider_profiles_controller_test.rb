require "test_helper"

class ServiceProviderProfilesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(full_name: "Zé Prestador", email: "ze.provider@example.com", password: "Secret123!", password_confirmation: "Secret123!")
    @token = Auth::RefreshTokenService.issue(user: @user)[:access_token]
    @category = ServiceCategory.create!(name: "Eletricista")
  end

  test "create applies for a provider profile as pending_review" do
    post api_v1_service_provider_profiles_url,
      params: { service_provider_profile: { bio: "10 anos de experiência", city: "Luanda", base_price: 5_000, service_category_ids: [ @category.id ] } },
      headers: { "Authorization" => "Bearer #{@token}" }

    assert_response :created
    body = JSON.parse(response.body)
    assert_equal "pending_review", body.dig("provider", "status")
    assert_equal [ @category.name ], body.dig("provider", "categories").map { |c| c["name"] }
  end

  test "rejects a second application from the same user" do
    ServiceProviderProfile.create!(user: @user, city: "Luanda", base_price: 5_000)

    post api_v1_service_provider_profiles_url,
      params: { service_provider_profile: { bio: "x", city: "Luanda", base_price: 5_000 } },
      headers: { "Authorization" => "Bearer #{@token}" }

    assert_response :unprocessable_entity
  end

  test "me returns the current user's own application" do
    ServiceProviderProfile.create!(user: @user, city: "Luanda", base_price: 5_000)

    get api_v1_my_service_provider_profile_url, headers: { "Authorization" => "Bearer #{@token}" }

    assert_response :ok
  end

  test "index lists only approved providers" do
    approved = ServiceProviderProfile.create!(user: @user, city: "Luanda", base_price: 5_000, status: "approved")
    other_user = User.create!(full_name: "Outro", email: "outro.provider@example.com", password: "Secret123!", password_confirmation: "Secret123!")
    ServiceProviderProfile.create!(user: other_user, city: "Luanda", base_price: 5_000)

    get api_v1_service_provider_profiles_url

    assert_response :ok
    ids = JSON.parse(response.body)["providers"].map { |p| p["id"] }
    assert_includes ids, approved.id
    assert_equal 1, ids.length
  end

  test "show forbids viewing another user's pending application" do
    profile = ServiceProviderProfile.create!(user: @user, city: "Luanda", base_price: 5_000)
    other_user = User.create!(full_name: "Outro", email: "outro.show@example.com", password: "Secret123!", password_confirmation: "Secret123!")
    other_token = Auth::RefreshTokenService.issue(user: other_user)[:access_token]

    get api_v1_service_provider_profile_url(profile), headers: { "Authorization" => "Bearer #{other_token}" }

    assert_response :forbidden
  end

  test "update allows the owner to change bio and categories" do
    profile = ServiceProviderProfile.create!(user: @user, city: "Luanda", base_price: 5_000)

    patch api_v1_service_provider_profile_url(profile),
      params: { service_provider_profile: { bio: "Atualizado", service_category_ids: [ @category.id ] } },
      headers: { "Authorization" => "Bearer #{@token}" }

    assert_response :ok
    assert_equal "Atualizado", JSON.parse(response.body).dig("provider", "bio")
  end

  test "update forbids a non-owner from editing the profile" do
    profile = ServiceProviderProfile.create!(user: @user, city: "Luanda", base_price: 5_000)
    other_user = User.create!(full_name: "Outro", email: "outro.update@example.com", password: "Secret123!", password_confirmation: "Secret123!")
    other_token = Auth::RefreshTokenService.issue(user: other_user)[:access_token]

    patch api_v1_service_provider_profile_url(profile),
      params: { service_provider_profile: { bio: "Hackeado" } },
      headers: { "Authorization" => "Bearer #{other_token}" }

    assert_response :forbidden
  end
end
