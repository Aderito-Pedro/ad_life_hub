require "test_helper"

class ReviewTest < ActiveSupport::TestCase
  setup do
    @customer = User.create!(full_name: "Cliente Teste", email: "cliente.review@example.com", password: "Secret123!", password_confirmation: "Secret123!")
    provider_user = User.create!(full_name: "Prestador Teste", email: "prestador.review@example.com", password: "Secret123!", password_confirmation: "Secret123!")
    @profile = ServiceProviderProfile.create!(user: provider_user, city: "Luanda", base_price: 5_000)
    category = ServiceCategory.create!(name: "Mecânico")
    @request = ServiceRequest.create!(
      customer: @customer, service_provider_profile: @profile, service_category: category,
      description: "Rever travões", address: "Rua Teste", scheduled_at: 1.day.from_now,
      status: "completed", quoted_price: 10_000
    )
  end

  test "invalid with a rating outside 1..5" do
    review = Review.new(user: @customer, reviewable: @request, rating: 6)
    assert_not review.valid?
  end

  test "invalid with a second review from the same user for the same request" do
    Review.create!(user: @customer, reviewable: @request, rating: 5)
    duplicate = Review.new(user: @customer, reviewable: @request, rating: 3)

    assert_not duplicate.valid?
  end

  test "creating a review recalculates the provider's average rating" do
    Review.create!(user: @customer, reviewable: @request, rating: 4)

    assert_equal 4.0, @profile.reload.average_rating.to_f
    assert_equal 1, @profile.reload.reviews_count
  end
end
