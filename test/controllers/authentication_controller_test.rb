require "test_helper"

class AuthenticationControllerTest < ActionDispatch::IntegrationTest
  test "register creates a user, a device session and returns a token pair" do
    post api_v1_register_url, params: {
      user: {
        full_name: "João Pereira",
        email: "joao@example.com",
        password: "Secret123!",
        password_confirmation: "Secret123!"
      }
    }

    assert_response :created
    body = JSON.parse(response.body)
    assert body["token"].present?
    assert body["refresh_token"].present?
    assert_equal 1, User.find_by(email: "joao@example.com").device_sessions.count
  end

  test "login authenticates a valid user" do
    user = User.create!(full_name: "Maria Silva", email: "maria@example.com", password: "Secret123!", password_confirmation: "Secret123!")

    post api_v1_login_url, params: { email: user.email, password: "Secret123!" }

    assert_response :ok
    body = JSON.parse(response.body)
    assert body["token"].present?
    assert body["refresh_token"].present?
    assert AuditLog.exists?(action: "auth.login", user_id: user.id)
  end

  test "login rejects an unknown email" do
    post api_v1_login_url, params: { email: "unknown@example.com", password: "Secret123!" }

    assert_response :unauthorized
    assert_equal "Credenciais inválidas", JSON.parse(response.body)["error"]
    assert AuditLog.exists?(action: "auth.login_failed")
  end

  test "login rejects a wrong password" do
    user = User.create!(full_name: "Maria Silva", email: "maria@example.com", password: "Secret123!", password_confirmation: "Secret123!")

    post api_v1_login_url, params: { email: user.email, password: "WrongPass1!" }

    assert_response :unauthorized
  end

  test "login rejects a suspended account" do
    user = User.create!(full_name: "Maria Silva", email: "maria@example.com", password: "Secret123!", password_confirmation: "Secret123!", status: "suspended")

    post api_v1_login_url, params: { email: user.email, password: "Secret123!" }

    assert_response :forbidden
  end

  test "refresh issues a new token pair and rotates the refresh token" do
    user = User.create!(full_name: "Maria Silva", email: "maria@example.com", password: "Secret123!", password_confirmation: "Secret123!")
    issued = Auth::RefreshTokenService.issue(user: user)

    post api_v1_refresh_url, params: { refresh_token: issued[:refresh_token] }

    assert_response :ok
    body = JSON.parse(response.body)
    assert body["token"].present?
    assert_not_equal issued[:refresh_token], body["refresh_token"]
  end

  test "refresh rejects an invalid refresh token" do
    post api_v1_refresh_url, params: { refresh_token: "not-a-real-token" }

    assert_response :unauthorized
  end

  test "refresh rejects a revoked session" do
    user = User.create!(full_name: "Maria Silva", email: "maria@example.com", password: "Secret123!", password_confirmation: "Secret123!")
    issued = Auth::RefreshTokenService.issue(user: user)
    issued[:device_session].revoke!

    post api_v1_refresh_url, params: { refresh_token: issued[:refresh_token] }

    assert_response :unauthorized
  end

  test "logout revokes the current device session" do
    user = User.create!(full_name: "Maria Silva", email: "maria@example.com", password: "Secret123!", password_confirmation: "Secret123!")
    issued = Auth::RefreshTokenService.issue(user: user)

    delete api_v1_logout_url, headers: { "Authorization" => "Bearer #{issued[:access_token]}" }

    assert_response :ok
    assert issued[:device_session].reload.revoked?
    assert AuditLog.exists?(action: "auth.logout", user_id: user.id)
  end
end
