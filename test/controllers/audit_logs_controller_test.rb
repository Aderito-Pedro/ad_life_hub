require "test_helper"

class AuditLogsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @staff = User.create!(full_name: "Bruno Sacramento", email: "bruno.audit@example.com", password: "Secret123!", password_confirmation: "Secret123!", role: "admin")
    @staff_token = Auth::RefreshTokenService.issue(user: @staff)[:access_token]
    @customer = User.create!(full_name: "Marta Dias", email: "marta.audit@example.com", password: "Secret123!", password_confirmation: "Secret123!")
    @customer_token = Auth::RefreshTokenService.issue(user: @customer)[:access_token]

    Audit::RecordEvent.call(action: "auth.login", user: @customer)
    Audit::RecordEvent.call(action: "payments.approved", user: @customer)
  end

  test "staff can list audit logs" do
    get api_v1_audit_logs_url, headers: { "Authorization" => "Bearer #{@staff_token}" }

    assert_response :success
    body = JSON.parse(response.body)
    assert body["audit_logs"].size >= 2
  end

  test "staff can filter audit logs by event" do
    get api_v1_audit_logs_url, params: { event: "auth.login" }, headers: { "Authorization" => "Bearer #{@staff_token}" }

    assert_response :success
    actions = JSON.parse(response.body)["audit_logs"].map { |log| log["action"] }
    assert_equal [ "auth.login" ], actions.uniq
  end

  test "customers cannot list audit logs" do
    get api_v1_audit_logs_url, headers: { "Authorization" => "Bearer #{@customer_token}" }

    assert_response :forbidden
  end
end
