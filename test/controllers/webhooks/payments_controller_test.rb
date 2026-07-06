require "test_helper"

module Webhooks
  class PaymentsControllerTest < ActionDispatch::IntegrationTest
    setup do
      @user = User.create!(full_name: "Marta Dias", email: "marta.webhook@example.com", password: "Secret123!", password_confirmation: "Secret123!")
      @order = @user.orders.create!(status: "pending", payment_status: "unpaid", total_amount: 15_000, delivery_fee: 1_500, delivery_address: "Rua Teste 123")
      @gateway = Payments::Gateways::MockGateway.new
      @initiation = Payments::InitiatePayment.call(payable: @order, gateway: @gateway)
    end

    test "confirms an approved payment and marks the order as paid" do
      body, signature = @gateway.sign(reference: @initiation[:transaction].reference, status: "approved")

      post api_v1_webhooks_url(provider: "mock_gateway"),
        params: body,
        headers: { "X-Payment-Signature" => signature, "Content-Type" => "application/json" }

      assert_response :success
      assert @order.reload.paid?
    end

    test "rejects a callback with an invalid signature" do
      body, = @gateway.sign(reference: @initiation[:transaction].reference, status: "approved")

      post api_v1_webhooks_url(provider: "mock_gateway"),
        params: body,
        headers: { "X-Payment-Signature" => "forged", "Content-Type" => "application/json" }

      assert_response :unauthorized
      assert @order.reload.payment_unpaid?
    end

    test "returns not found for an unknown provider" do
      post api_v1_webhooks_url(provider: "unknown_gateway"),
        params: "{}",
        headers: { "X-Payment-Signature" => "anything", "Content-Type" => "application/json" }

      assert_response :not_found
    end
  end
end
