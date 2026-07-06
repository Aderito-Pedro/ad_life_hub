require "test_helper"

class ServiceProviderProfileTest < ActiveSupport::TestCase
  def create_user(email: "prestador@example.com")
    User.create!(full_name: "Prestador Teste", email: email, password: "Secret123!", password_confirmation: "Secret123!")
  end

  test "defaults to pending_review" do
    profile = ServiceProviderProfile.create!(user: create_user, city: "Luanda", base_price: 5_000)
    assert profile.pending_review?
  end

  test "invalid with a second profile for the same user" do
    user = create_user
    ServiceProviderProfile.create!(user: user, city: "Luanda", base_price: 5_000)
    duplicate = ServiceProviderProfile.new(user: user, city: "Luanda", base_price: 5_000)

    assert_not duplicate.valid?
  end

  test "approve! marks the profile as approved and promotes the user role" do
    user = create_user
    profile = ServiceProviderProfile.create!(user: user, city: "Luanda", base_price: 5_000)

    profile.approve!

    assert profile.approved?
    assert user.reload.service_provider?
  end

  test "reject! marks the profile as rejected without touching the user role" do
    user = create_user
    profile = ServiceProviderProfile.create!(user: user, city: "Luanda", base_price: 5_000)

    profile.reject!

    assert profile.rejected?
    assert user.reload.customer?
  end

  test "recalculate_rating! averages the ratings of all its service requests" do
    provider_user = create_user
    profile = ServiceProviderProfile.create!(user: provider_user, city: "Luanda", base_price: 5_000)
    category = ServiceCategory.create!(name: "Eletricista")
    customer = create_user(email: "cliente@example.com")

    request_one = ServiceRequest.create!(
      customer: customer, service_provider_profile: profile, service_category: category,
      description: "Trocar tomada", address: "Rua 1", scheduled_at: 1.day.from_now,
      status: "completed", quoted_price: 5_000
    )
    request_two = ServiceRequest.create!(
      customer: customer, service_provider_profile: profile, service_category: category,
      description: "Instalar candeeiro", address: "Rua 2", scheduled_at: 2.days.from_now,
      status: "completed", quoted_price: 5_000
    )
    customer.reviews.create!(reviewable: request_one, rating: 5)
    customer.reviews.create!(reviewable: request_two, rating: 3)

    profile.reload
    assert_equal 2, profile.reviews_count
    assert_equal 4.0, profile.average_rating.to_f
  end
end
