class Rack::Attack
  throttle("req/ip", limit: 300, period: 5.minutes) do |req|
    req.ip
  end

  # Trava força bruta de login/registo por IP, independentemente da conta alvo.
  throttle("auth/ip", limit: 10, period: 1.minute) do |req|
    req.ip if auth_endpoint?(req)
  end

  # Trava força bruta/credential-stuffing contra uma conta específica, mesmo
  # que o atacante distribua os pedidos por vários IPs.
  throttle("auth/email", limit: 5, period: 20.minutes) do |req|
    if auth_endpoint?(req)
      email = req.params["email"] || req.params.dig("user", "email")
      email.to_s.downcase.presence
    end
  end

  # Trava tentativas de força-bruta contra a assinatura do webhook de
  # pagamentos, endpoint público por natureza (chamado pelo gateway).
  throttle("payments_webhook/ip", limit: 60, period: 1.minute) do |req|
    req.ip if payments_webhook_endpoint?(req)
  end

  def self.auth_endpoint?(req)
    req.path.match?(%r{\A/api/v1/(login|register)\z}) && req.post?
  end

  def self.payments_webhook_endpoint?(req)
    req.path.match?(%r{\A/api/v1/webhooks/payments/}) && req.post?
  end

  self.throttled_responder = lambda do |request|
    [
      429,
      { "Content-Type" => "application/json" },
      [ { error: "Demasiados pedidos. Tente novamente mais tarde." }.to_json ]
    ]
  end
end
