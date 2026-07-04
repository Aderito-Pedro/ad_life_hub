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

    @current_user = User.find_by(id: payload["sub"])
    return render(json: { error: "Utilizador não encontrado" }, status: :unauthorized) unless @current_user
  end

  def current_user
    @current_user
  end
end
