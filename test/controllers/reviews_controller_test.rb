require "test_helper"

class ReviewsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @customer = User.create!(full_name: "Cliente Teste", email: "cliente.rev@example.com", password: "Secret123!", password_confirmation: "Secret123!")
    @customer_token = Auth::RefreshTokenService.issue(user: @customer)[:access_token]

    provider_user = User.create!(full_name: "Prestador Teste", email: "prestador.rev@example.com", password: "Secret123!", password_confirmation: "Secret123!")
    @profile = ServiceProviderProfile.create!(user: provider_user, city: "Luanda", base_price: 5_000, status: "approved")
    category = ServiceCategory.create!(name: "Professor")

    # Nota: chama-se @service_request, não @request — este último já é usado
    # internamente pelo ActionDispatch::IntegrationTest para o pedido HTTP
    # atual, e seria silenciosamente substituído a cada `post`/`get`.
    @service_request = ServiceRequest.create!(
      customer: @customer, service_provider_profile: @profile, service_category: category,
      description: "Explicações de matemática", address: "Rua Teste", scheduled_at: 1.day.from_now,
      status: "completed", quoted_price: 3_000
    )
  end

  test "customer reviews a completed request" do
    post api_v1_service_request_review_url(@service_request), params: { rating: 5, comment: "Excelente" }, headers: { "Authorization" => "Bearer #{@customer_token}" }

    assert_response :created
    assert_equal 5.0, @profile.reload.average_rating.to_f
  end

  test "rejects a review for a request that is not yet completed" do
    @service_request.update_column(:status, "confirmed")

    post api_v1_service_request_review_url(@service_request), params: { rating: 5 }, headers: { "Authorization" => "Bearer #{@customer_token}" }

    assert_response :unprocessable_entity
  end

  test "rejects a second review for the same request" do
    post api_v1_service_request_review_url(@service_request), params: { rating: 5 }, headers: { "Authorization" => "Bearer #{@customer_token}" }

    post api_v1_service_request_review_url(@service_request), params: { rating: 2 }, headers: { "Authorization" => "Bearer #{@customer_token}" }

    assert_response :unprocessable_entity
  end

  test "index lists a provider's reviews publicly" do
    Review.create!(user: @customer, reviewable: @service_request, rating: 4, comment: "Bom trabalho")

    get api_v1_service_provider_profile_reviews_url(@profile)

    assert_response :ok
    assert_equal 1, JSON.parse(response.body)["reviews"].length
  end
end
