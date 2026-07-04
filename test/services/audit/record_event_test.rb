require "test_helper"

module Audit
  class RecordEventTest < ActiveSupport::TestCase
    test "creates an audit log with the given attributes" do
      user = users(:one)
      order = orders(:one)

      log = RecordEvent.call(action: "payments.initiated", user: user, auditable: order, metadata: { foo: "bar" })

      assert log.persisted?
      assert_equal "payments.initiated", log.action
      assert_equal user, log.user
      assert_equal order, log.auditable
      assert_equal({ "foo" => "bar" }, log.metadata)
    end

    test "never raises when persistence fails, and logs the error instead" do
      result = nil
      assert_nothing_raised { result = RecordEvent.call(action: nil) }
      assert_nil result
    end
  end
end
