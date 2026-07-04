module Authenticable
  extend ActiveSupport::Concern

  included do
    before_action :authenticate_request
  end

  private

  def authenticate_request
    token = request.headers["Authorization"].to_s.split.last
    return render(json: { error: "Token de autenticação ausente" }, status: :unauthorized) if token.blank?

    payload = Auth::TokenService.decode(token)
    return render(json: { error: "Token inválido" }, status: :unauthorized) unless payload

    @current_device_session = DeviceSession.find_by(id: payload["sid"])
    return render(json: { error: "Sessão inválida ou terminada" }, status: :unauthorized) unless @current_device_session&.usable?

    @current_user = @current_device_session.user
    return render(json: { error: "Utilizador não encontrado" }, status: :unauthorized) unless @current_user
    return render(json: { error: "Conta inativa ou suspensa" }, status: :forbidden) unless @current_user.usable?

    @current_device_session.touch(:last_seen_at)
  end

  def current_user
    @current_user
  end

  def current_device_session
    @current_device_session
  end
end
