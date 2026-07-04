require "test_helper"

class AuthenticationControllerTest < ActionDispatch::IntegrationTest
  test "register creates a user and returns token" do
    post api_v1_register_url, params: {
      user: {
        full_name: "João Pereira",
        email: "joao@example.com",
        password: "Secret123!",
        password_confirmation: "Secret123!"
      }
    }

    assert_response :created
    assert JSON.parse(response.body)["token"].present?
  end

  test "login authenticates a valid user" do
    user = User.create!(full_name: "Maria Silva", email: "maria@example.com", password: "Secret123!", password_confirmation: "Secret123!")

    post api_v1_login_url, params: { email: user.email, password: "Secret123!" }

    assert_response :ok
    assert JSON.parse(response.body)["token"].present?
  end
end
