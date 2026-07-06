require "test_helper"

class ServiceRequestsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @customer = User.create!(full_name: "Cliente Teste", email: "cliente.sreq@example.com", password: "Secret123!", password_confirmation: "Secret123!")
    @customer_token = Auth::RefreshTokenService.issue(user: @customer)[:access_token]

    @provider_user = User.create!(full_name: "Prestador Teste", email: "prestador.sreq@example.com", password: "Secret123!", password_confirmation: "Secret123!")
    @provider_token = Auth::RefreshTokenService.issue(user: @provider_user)[:access_token]
    @profile = ServiceProviderProfile.create!(user: @provider_user, city: "Luanda", base_price: 5_000, status: "approved")

    @category = ServiceCategory.create!(name: "Canalizador")
  end

  def create_request!
    ServiceRequest.create!(
      customer: @customer, service_provider_profile: @profile, service_category: @category,
      description: "Reparar fuga", address: "Rua Teste 1", scheduled_at: 1.day.from_now
    )
  end

  test "customer creates a service request for an approved provider" do
    post api_v1_service_requests_url,
      params: {
        service_provider_profile_id: @profile.id, service_category_id: @category.id,
        description: "Reparar torneira", address: "Rua Teste 2", scheduled_at: 1.day.from_now
      },
      headers: { "Authorization" => "Bearer #{@customer_token}" }

    assert_response :created
    assert_equal "pending", JSON.parse(response.body).dig("service_request", "status")
  end

  test "provider confirms a pending request with a quoted price" do
    request = create_request!

    post confirm_api_v1_service_request_url(request), params: { quoted_price: 7_500 }, headers: { "Authorization" => "Bearer #{@provider_token}" }

    assert_response :ok
    body = JSON.parse(response.body)
    assert_equal "confirmed", body.dig("service_request", "status")
    assert_equal "7500.0", body.dig("service_request", "quoted_price")
  end

  test "the customer cannot confirm their own request" do
    request = create_request!

    post confirm_api_v1_service_request_url(request), params: { quoted_price: 7_500 }, headers: { "Authorization" => "Bearer #{@customer_token}" }

    assert_response :forbidden
  end

  test "provider rejects a pending request" do
    request = create_request!

    post reject_api_v1_service_request_url(request), headers: { "Authorization" => "Bearer #{@provider_token}" }

    assert_response :ok
    assert_equal "rejected", JSON.parse(response.body).dig("service_request", "status")
  end

  test "full lifecycle: confirm, start, complete" do
    request = create_request!

    post confirm_api_v1_service_request_url(request), params: { quoted_price: 7_500 }, headers: { "Authorization" => "Bearer #{@provider_token}" }
    post start_api_v1_service_request_url(request), headers: { "Authorization" => "Bearer #{@provider_token}" }
    post complete_api_v1_service_request_url(request), headers: { "Authorization" => "Bearer #{@provider_token}" }

    assert_response :ok
    assert_equal "completed", JSON.parse(response.body).dig("service_request", "status")
  end

  test "customer cancels a pending request" do
    request = create_request!

    post cancel_api_v1_service_request_url(request), headers: { "Authorization" => "Bearer #{@customer_token}" }

    assert_response :ok
    assert_equal "cancelled", JSON.parse(response.body).dig("service_request", "status")
  end

  test "customer cannot cancel a request already in progress" do
    request = create_request!
    request.confirm!(quoted_price: 7_500)
    request.start!

    post cancel_api_v1_service_request_url(request), headers: { "Authorization" => "Bearer #{@customer_token}" }

    assert_response :forbidden
  end

  test "a stranger cannot see the request" do
    request = create_request!
    stranger = User.create!(full_name: "Estranho", email: "estranho.sreq@example.com", password: "Secret123!", password_confirmation: "Secret123!")
    stranger_token = Auth::RefreshTokenService.issue(user: stranger)[:access_token]

    get api_v1_service_request_url(request), headers: { "Authorization" => "Bearer #{stranger_token}" }

    assert_response :forbidden
  end

  test "index scopes to the current user's requests as customer or provider" do
    mine_as_customer = create_request!
    other_customer = User.create!(full_name: "Outro Cliente", email: "outro.sreq@example.com", password: "Secret123!", password_confirmation: "Secret123!")
    ServiceRequest.create!(
      customer: other_customer, service_provider_profile: @profile, service_category: @category,
      description: "Outra reparação", address: "Rua Teste 3", scheduled_at: 1.day.from_now
    )

    get api_v1_service_requests_url, headers: { "Authorization" => "Bearer #{@customer_token}" }

    assert_response :ok
    ids = JSON.parse(response.body)["service_requests"].map { |r| r["id"] }
    assert_equal [ mine_as_customer.id ], ids
  end
end
