module Api
  module V1
    module Admin
      class UsersController < ApplicationController
        include Authenticable

        def index
          authorize User
          users = policy_scope(User).order(created_at: :desc)
          users = users.where(role: params[:role]) if params[:role].present?
          users = users.where(status: params[:status]) if params[:status].present?
          users = users.where("email ILIKE :q OR full_name ILIKE :q", q: "%#{params[:q]}%") if params[:q].present?
          pagy, users = pagy(users)

          render json: { users: users.map { |user| user_payload(user) }, meta: pagy_metadata(pagy) }, status: :ok
        end

        def show
          user = User.find(params[:id])
          authorize user

          render json: { user: user_payload(user) }, status: :ok
        end

        def update
          user = User.find(params[:id])
          update_role(user) if params[:role].present?
          update_status(user) if params[:status].present?

          render json: { user: user_payload(user.reload) }, status: :ok
        rescue ArgumentError => e
          render json: { error: e.message }, status: :unprocessable_entity
        end

        private

        def update_role(user)
          authorize user, :update_role?
          previous_role = user.role
          user.update!(role: params[:role])
          Audit::RecordEvent.call(action: "admin.user_role_changed", user: current_user, auditable: user, metadata: { from: previous_role, to: user.role }, request: request)
        end

        def update_status(user)
          authorize user, :update_status?
          previous_status = user.status
          user.update!(status: params[:status])
          Audit::RecordEvent.call(action: "admin.user_status_changed", user: current_user, auditable: user, metadata: { from: previous_status, to: user.status }, request: request)
        end

        def user_payload(user)
          {
            id: user.id,
            full_name: user.full_name,
            email: user.email,
            role: user.role,
            status: user.status,
            phone: user.phone,
            last_login_at: user.last_login_at,
            created_at: user.created_at
          }
        end
      end
    end
  end
end
