require "test_helper"

class FavoriteTest < ActiveSupport::TestCase
  test "invalid when the user already favorited the same product" do
    duplicate = Favorite.new(user: users(:one), product: products(:one))
    assert_not duplicate.valid?
    assert_includes duplicate.errors[:user_id], "has already been taken"
  end

  test "valid when a different user favorites the same product" do
    favorite = Favorite.new(user: users(:two), product: products(:one))
    assert favorite.valid?
  end
end
