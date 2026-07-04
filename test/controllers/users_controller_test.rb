require "test_helper"

class UsersControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(full_name: "Carlos Silva", email: "carlos@example.com", password: "Secret123!", password_confirmation: "Secret123!")
    @token = Auth::TokenService.encode(@user)
  end

  test "me returns the authenticated user profile" do
    get api_v1_me_url, headers: { "Authorization" => "Bearer #{@token}" }

    assert_response :ok
    assert_equal @user.email, JSON.parse(response.body)["user"]["email"]
  end

  test "update changes the user profile" do
    patch api_v1_profile_url, params: { user: { full_name: "Carlos Updated" } }, headers: { "Authorization" => "Bearer #{@token}" }

    assert_response :ok
    assert_equal "Carlos Updated", JSON.parse(response.body)["user"]["full_name"]
  end
end
