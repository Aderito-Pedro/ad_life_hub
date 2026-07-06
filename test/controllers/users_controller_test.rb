require "test_helper"

class UsersControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(full_name: "Carlos Silva", email: "carlos@example.com", password: "Secret123!", password_confirmation: "Secret123!")
    @issued = Auth::RefreshTokenService.issue(user: @user)
    @token = @issued[:access_token]
  end

  test "me returns the authenticated user profile" do
    get api_v1_me_url, headers: { "Authorization" => "Bearer #{@token}" }

    assert_response :ok
    assert_equal @user.email, JSON.parse(response.body)["user"]["email"]
  end

  test "me rejects requests without a token" do
    get api_v1_me_url

    assert_response :unauthorized
  end

  test "me rejects a token for a revoked session" do
    @issued[:device_session].revoke!

    get api_v1_me_url, headers: { "Authorization" => "Bearer #{@token}" }

    assert_response :unauthorized
  end

  test "me rejects a token for a suspended account" do
    @user.update!(status: "suspended")

    get api_v1_me_url, headers: { "Authorization" => "Bearer #{@token}" }

    assert_response :forbidden
  end

  test "update changes the user profile" do
    patch api_v1_profile_url, params: { user: { full_name: "Carlos Updated" } }, headers: { "Authorization" => "Bearer #{@token}" }

    assert_response :ok
    assert_equal "Carlos Updated", JSON.parse(response.body)["user"]["full_name"]
  end

  test "update accepts an avatar of an allowed content type" do
    avatar = fixture_file_upload("test_product_image.png", "image/png")

    patch api_v1_profile_url, params: { user: { avatar: avatar } }, headers: { "Authorization" => "Bearer #{@token}" }

    assert_response :ok
    assert @user.reload.avatar.attached?
    assert_not_nil JSON.parse(response.body)["user"]["avatar_url"]
  end

  test "update rejects an avatar with a disallowed content type" do
    file = fixture_file_upload("test_invalid_file.txt", "text/plain")

    patch api_v1_profile_url, params: { user: { avatar: file } }, headers: { "Authorization" => "Bearer #{@token}" }

    assert_response :unprocessable_entity
    assert_not @user.reload.avatar.attached?
  end

  test "change_password revokes other device sessions but keeps the current one" do
    other_session = Auth::RefreshTokenService.issue(user: @user)

    put api_v1_password_url, params: {
      current_password: "Secret123!",
      password: "NewSecret123!",
      password_confirmation: "NewSecret123!"
    }, headers: { "Authorization" => "Bearer #{@token}" }

    assert_response :ok
    assert_not @issued[:device_session].reload.revoked?
    assert other_session[:device_session].reload.revoked?
  end

  test "change_password rejects an incorrect current password" do
    put api_v1_password_url, params: {
      current_password: "WrongPass1!",
      password: "NewSecret123!",
      password_confirmation: "NewSecret123!"
    }, headers: { "Authorization" => "Bearer #{@token}" }

    assert_response :unauthorized
  end
end
