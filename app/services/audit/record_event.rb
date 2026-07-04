module Audit
  # Best-effort: uma falha ao gravar auditoria nunca deve impedir a operação
  # principal do utilizador (RN03). Erros são apenas registados no logger.
  class RecordEvent
    def self.call(action:, user: nil, auditable: nil, metadata: {}, request: nil)
      AuditLog.create!(
        user: user,
        action: action,
        auditable: auditable,
        metadata: metadata,
        ip_address: request&.remote_ip,
        user_agent: request&.user_agent
      )
    rescue StandardError => e
      Rails.logger.error("[Audit::RecordEvent] falha ao registar '#{action}': #{e.class} #{e.message}")
      nil
    end
  end
end
