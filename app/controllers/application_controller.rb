class ApplicationController < ActionController::Base
  include Pundit::Authorization
  include Pagy::Backend

  protect_from_forgery with: :null_session
  skip_before_action :verify_authenticity_token, if: :json_request?

  allow_browser versions: :modern
  stale_when_importmap_changes

  # A ordem importa: quando várias rescue_from correspondem a uma excepção
  # (por ancestralidade), o Rails usa a última declarada. O StandardError
  # (rede de segurança) fica primeiro para que os handlers mais específicos,
  # declarados depois, tenham sempre prioridade.
  rescue_from StandardError, with: :internal_server_error
  rescue_from Pundit::NotAuthorizedError, with: :forbidden
  rescue_from ActiveRecord::RecordNotFound, with: :not_found
  rescue_from ActionController::ParameterMissing, with: :bad_request
  rescue_from ActiveRecord::RecordInvalid, with: :unprocessable_entity_error

  private

  def json_request?
    request.format.json? || request.content_type.to_s.include?("application/json")
  end

  # Rede de segurança: garante que a API nunca devolve uma página HTML de
  # erro, mesmo quando um controlador específico não trata a excepção. As
  # respostas com mensagens mais úteis continuam a ser tratadas localmente em
  # cada controlador quando fizer sentido (ex: "Pedido não encontrado").
  def forbidden(exception)
    Audit::RecordEvent.call(
      action: "security.access_denied",
      user: (current_user if respond_to?(:current_user, true)),
      auditable: exception.record.is_a?(ActiveRecord::Base) ? exception.record : nil,
      metadata: { policy: exception.policy.class.name, query: exception.query.to_s },
      request: request
    )

    render json: { error: "Não tem permissão para executar esta ação" }, status: :forbidden
  end

  def not_found
    render json: { error: "Recurso não encontrado" }, status: :not_found
  end

  def bad_request(exception)
    render json: { error: exception.message }, status: :bad_request
  end

  def unprocessable_entity_error(exception)
    render json: { errors: exception.record.errors.full_messages }, status: :unprocessable_entity
  end

  def internal_server_error(exception)
    Rails.logger.error("[#{exception.class}] #{exception.message}\n#{exception.backtrace&.first(10)&.join("\n")}")
    render json: { error: "Erro interno do servidor" }, status: :internal_server_error
  end
end
