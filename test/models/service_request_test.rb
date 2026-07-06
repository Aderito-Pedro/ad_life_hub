require "test_helper"

class ServiceRequestTest < ActiveSupport::TestCase
  setup do
    @customer = User.create!(full_name: "Cliente Teste", email: "cliente.sr@example.com", password: "Secret123!", password_confirmation: "Secret123!")
    provider_user = User.create!(full_name: "Prestador Teste", email: "prestador.sr@example.com", password: "Secret123!", password_confirmation: "Secret123!")
    @profile = ServiceProviderProfile.create!(user: provider_user, city: "Luanda", base_price: 5_000)
    @category = ServiceCategory.create!(name: "Canalizador")
  end

  def build_request(attributes = {})
    ServiceRequest.new({
      customer: @customer, service_provider_profile: @profile, service_category: @category,
      description: "Reparar fuga", address: "Rua Teste 1", scheduled_at: 1.day.from_now
    }.merge(attributes))
  end

  test "valid while pending without a quoted_price" do
    assert build_request.valid?
  end

  test "invalid without a quoted_price once confirmed" do
    request = build_request(status: "confirmed")
    assert_not request.valid?
    assert_includes request.errors.attribute_names, :quoted_price
  end

  test "confirm! sets the quoted price and moves to confirmed" do
    request = build_request.tap(&:save!)
    request.confirm!(quoted_price: 7_500)

    assert request.confirmed?
    assert_equal 7_500, request.quoted_price.to_f
  end

  test "confirm! raises when the request is not pending" do
    request = build_request(status: "cancelled", quoted_price: 1).tap(&:save!)

    assert_raises(ServiceRequest::InvalidTransitionError) do
      request.confirm!(quoted_price: 7_500)
    end
  end

  test "the full happy path: pending -> confirmed -> in_progress -> completed" do
    request = build_request.tap(&:save!)

    request.confirm!(quoted_price: 7_500)
    request.start!
    request.complete!

    assert request.completed?
  end

  test "cancellable? is true only while pending or confirmed" do
    request = build_request.tap(&:save!)
    assert request.cancellable?

    request.confirm!(quoted_price: 7_500)
    assert request.cancellable?

    request.start!
    assert_not request.cancellable?
  end

  test "cancel! raises once the work has started" do
    request = build_request.tap(&:save!)
    request.confirm!(quoted_price: 7_500)
    request.start!

    assert_raises(ServiceRequest::InvalidTransitionError) do
      request.cancel!
    end
  end

  test "payment_amount and billing_user delegate to quoted_price and customer" do
    request = build_request(status: "confirmed", quoted_price: 7_500).tap(&:save!)

    assert_equal 7_500.0, request.payment_amount
    assert_equal @customer.id, request.billing_user_id
    assert_equal @customer, request.billing_user
  end
end
