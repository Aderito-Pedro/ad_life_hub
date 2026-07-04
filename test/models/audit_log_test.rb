require "test_helper"

class AuditLogTest < ActiveSupport::TestCase
  test "invalid without an action" do
    log = AuditLog.new(action: nil)
    assert_not log.valid?
  end

  test "is immutable after creation" do
    log = AuditLog.create!(action: "auth.login")

    assert_raises(ActiveRecord::ReadOnlyRecord) { log.update!(action: "auth.logout") }
  end
end
