require "test_helper"

class PaymentsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(full_name: "Marta Dias", email: "marta@example.com", password: "Secret123!", password_confirmation: "Secret123!")
    @token = Auth::RefreshTokenService.issue(user: @user)[:access_token]
    @staff = User.create!(full_name: "Bruno Sacramento", email: "bruno@example.com", password: "Secret123!", password_confirmation: "Secret123!", role: "admin")
    @staff_token = Auth::RefreshTokenService.issue(user: @staff)[:access_token]
    @category = Category.create!(name: "Casa", slug: "casa", description: "Produtos domésticos")
    @product = Product.create!(name: "Mesa", slug: "mesa", description: "Mesa de jantar", price: 30_000, category: @category, stock_quantity: 10, published: true, active: true)
    @order = @user.orders.create!(status: "pending", payment_status: "unpaid", total_amount: 30_000, delivery_fee: 1500, delivery_address: "Rua Teste 123")
    @order.order_items.create!(product: @product, quantity: 1, unit_price: 30_000, subtotal: 30_000)
  end

  test "creates a payment for a pending order" do
    post api_v1_order_payment_url(@order), headers: { "Authorization" => "Bearer #{@token}" }

    assert_response :created
    body = JSON.parse(response.body)
    assert_equal "pending", body.dig("payment", "status")
    assert body["redirect_url"].present?
  end

  test "rejects a second payment while one is already in progress" do
    post api_v1_order_payment_url(@order), headers: { "Authorization" => "Bearer #{@token}" }
    assert_response :created

    post api_v1_order_payment_url(@order), headers: { "Authorization" => "Bearer #{@token}" }

    assert_response :conflict
  end

  test "allows a new attempt after the previous one failed" do
    post api_v1_order_payment_url(@order), headers: { "Authorization" => "Bearer #{@token}" }
    @order.payment.update!(status: "failed")
    @order.payment.payment_transactions.last.update!(status: "failed")

    post api_v1_order_payment_url(@order), headers: { "Authorization" => "Bearer #{@token}" }

    assert_response :created
    assert_equal "pending", JSON.parse(response.body).dig("payment", "status")
  end

  test "forbids paying for another customer's order" do
    other_user = User.create!(full_name: "Outra Pessoa", email: "outra@example.com", password: "Secret123!", password_confirmation: "Secret123!")
    other_token = Auth::RefreshTokenService.issue(user: other_user)[:access_token]

    post api_v1_order_payment_url(@order), headers: { "Authorization" => "Bearer #{other_token}" }

    assert_response :not_found
  end

  test "returns the payment status with transaction history" do
    post api_v1_order_payment_url(@order), headers: { "Authorization" => "Bearer #{@token}" }

    get api_v1_order_payment_url(@order), headers: { "Authorization" => "Bearer #{@token}" }

    assert_response :success
    body = JSON.parse(response.body)
    assert_equal "pending", body.dig("payment", "status")
    assert_equal 1, body.dig("payment", "transactions").size
  end

  test "staff can refund an approved payment" do
    post api_v1_order_payment_url(@order), headers: { "Authorization" => "Bearer #{@token}" }
    reference = @order.payment.reload.gateway_reference
    gateway = Payments::Gateways::MockGateway.new
    body, signature = gateway.sign(reference: reference, status: "approved")
    post api_v1_webhooks_url(provider: "mock_gateway"), params: body, headers: { "X-Payment-Signature" => signature, "Content-Type" => "application/json" }
    assert_response :success

    post refund_api_v1_payment_url(@order.payment.reload), params: { reason: "cliente cancelou" }, headers: { "Authorization" => "Bearer #{@staff_token}" }

    assert_response :created
    assert_equal "refunded", JSON.parse(response.body).dig("payment", "status")
  end

  test "customers cannot refund payments" do
    post api_v1_order_payment_url(@order), headers: { "Authorization" => "Bearer #{@token}" }
    reference = @order.payment.reload.gateway_reference
    gateway = Payments::Gateways::MockGateway.new
    body, signature = gateway.sign(reference: reference, status: "approved")
    post api_v1_webhooks_url(provider: "mock_gateway"), params: body, headers: { "X-Payment-Signature" => signature, "Content-Type" => "application/json" }

    post refund_api_v1_payment_url(@order.payment.reload), headers: { "Authorization" => "Bearer #{@token}" }

    assert_response :forbidden
  end
end
