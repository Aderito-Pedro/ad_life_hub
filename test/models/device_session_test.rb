require "test_helper"

class DeviceSessionTest < ActiveSupport::TestCase
  test "usable? is true when not revoked and refresh token has not expired" do
    session = DeviceSession.create!(user: users(:one), refresh_token_digest: "digest", refresh_token_expires_at: 1.day.from_now)
    assert session.usable?
  end

  test "usable? is false once revoked" do
    session = DeviceSession.create!(user: users(:one), refresh_token_digest: "digest", refresh_token_expires_at: 1.day.from_now)
    session.revoke!

    assert_not session.usable?
    assert session.revoked?
    assert_not session.active
  end

  test "usable? is false when the refresh token has expired" do
    session = DeviceSession.create!(user: users(:one), refresh_token_digest: "digest", refresh_token_expires_at: 1.day.ago)
    assert_not session.usable?
    assert session.refresh_token_expired?
  end

  test "usable? is false without a refresh token expiry" do
    session = DeviceSession.create!(user: users(:one))
    assert_not session.usable?
  end
end
