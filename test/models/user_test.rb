require "test_helper"

class UserTest < ActiveSupport::TestCase
  def valid_attributes
    {
      full_name: "Carla Neto",
      email: "carla.neto@example.com",
      password: "Secret123!",
      password_confirmation: "Secret123!"
    }
  end

  test "valid with all required attributes" do
    assert User.new(valid_attributes).valid?
  end

  test "invalid without email" do
    user = User.new(valid_attributes.merge(email: nil))
    assert_not user.valid?
    assert_includes user.errors[:email], "can't be blank"
  end

  test "invalid with malformed email" do
    user = User.new(valid_attributes.merge(email: "not-an-email"))
    assert_not user.valid?
    assert_includes user.errors.attribute_names, :email
  end

  test "invalid with duplicate email regardless of case" do
    User.create!(valid_attributes)
    duplicate = User.new(valid_attributes.merge(email: valid_attributes[:email].upcase))

    assert_not duplicate.valid?
    assert_includes duplicate.errors[:email], "has already been taken"
  end

  test "normalizes email to lowercase and strips whitespace" do
    user = User.create!(valid_attributes.merge(email: "  Carla.Neto@Example.com "))
    assert_equal "carla.neto@example.com", user.email
  end

  test "invalid with a short password" do
    user = User.new(valid_attributes.merge(password: "123", password_confirmation: "123"))
    assert_not user.valid?
    assert_includes user.errors.attribute_names, :password
  end

  test "defaults role to customer" do
    user = User.create!(valid_attributes)
    assert user.customer?
  end

  test "defaults status to active" do
    user = User.create!(valid_attributes)
    assert user.status_active?
  end

  test "usable? is true for an active, non-deleted account" do
    user = User.create!(valid_attributes)
    assert user.usable?
  end

  test "usable? is false for a suspended account" do
    user = User.create!(valid_attributes.merge(status: "suspended"))
    assert_not user.usable?
  end

  test "usable? is false for a soft-deleted account" do
    user = User.create!(valid_attributes.merge(deleted_at: Time.current))
    assert_not user.usable?
  end

  test "staff? is true for admin, supervisor and operator roles" do
    %w[admin supervisor operator].each do |role|
      assert User.new(valid_attributes.merge(role: role)).staff?, "expected #{role} to be staff"
    end
  end

  test "staff? is false for customer, partner and service_provider roles" do
    %w[customer partner service_provider].each do |role|
      assert_not User.new(valid_attributes.merge(role: role)).staff?, "expected #{role} not to be staff"
    end
  end
end
