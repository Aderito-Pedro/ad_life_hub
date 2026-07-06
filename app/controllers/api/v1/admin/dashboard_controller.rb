module Api
  module V1
    module Admin
      class DashboardController < ApplicationController
        include Authenticable

        def show
          authorize :dashboard, :show?, policy_class: DashboardPolicy

          render json: {
            users: { total: User.count, by_role: User.group(:role).count },
            orders: { total: Order.count, by_status: Order.group(:status).count },
            payments: {
              approved_total: Payment.approved.sum(:amount),
              pending_count: Payment.pending.count
            },
            audit: {
              last_24h_count: AuditLog.where(created_at: 24.hours.ago..).count,
              recent: AuditLog.order(created_at: :desc).limit(10).map { |log| audit_log_payload(log) }
            }
          }, status: :ok
        end

        private

        def audit_log_payload(log)
          { id: log.id, action: log.action, user_id: log.user_id, created_at: log.created_at }
        end
      end
    end
  end
end
