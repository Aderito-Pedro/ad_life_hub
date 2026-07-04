require "test_helper"

class SessionsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(full_name: "Rita Alves", email: "rita@example.com", password: "Secret123!", password_confirmation: "Secret123!")
    @issued = Auth::RefreshTokenService.issue(user: @user, device_attributes: { device_name: "iPhone" })
    @token = @issued[:access_token]
  end

  test "index lists the user's active sessions" do
    Auth::RefreshTokenService.issue(user: @user, device_attributes: { device_name: "Android" })

    get api_v1_sessions_url, headers: { "Authorization" => "Bearer #{@token}" }

    assert_response :ok
    assert_equal 2, JSON.parse(response.body)["sessions"].count
  end

  test "destroy revokes another session belonging to the current user" do
    other = Auth::RefreshTokenService.issue(user: @user, device_attributes: { device_name: "Android" })

    delete api_v1_session_url(other[:device_session]), headers: { "Authorization" => "Bearer #{@token}" }

    assert_response :ok
    assert other[:device_session].reload.revoked?
  end

  test "destroy does not allow revoking another user's session" do
    other_user = User.create!(full_name: "Outra Pessoa", email: "outra@example.com", password: "Secret123!", password_confirmation: "Secret123!")
    other_session = Auth::RefreshTokenService.issue(user: other_user)

    delete api_v1_session_url(other_session[:device_session]), headers: { "Authorization" => "Bearer #{@token}" }

    assert_response :not_found
  end
end
