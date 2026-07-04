module Api
  module V1
    class AuditLogsController < ApplicationController
      include Authenticable

      def index
        authorize AuditLog

        logs = AuditLog.order(created_at: :desc)
        logs = logs.where(action: params[:event]) if params[:event].present?
        logs = logs.where(user_id: params[:user_id]) if params[:user_id].present?
        pagy, logs = pagy(logs)

        render json: { audit_logs: logs.map { |log| audit_log_payload(log) }, meta: pagy_metadata(pagy) }, status: :ok
      end

      private

      def audit_log_payload(log)
        {
          id: log.id,
          action: log.action,
          user_id: log.user_id,
          auditable_type: log.auditable_type,
          auditable_id: log.auditable_id,
          metadata: log.metadata,
          ip_address: log.ip_address,
          created_at: log.created_at
        }
      end
    end
  end
end
