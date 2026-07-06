module Api
  module V1
    class UsersController < ApplicationController
      include Authenticable

      def me
        render json: {
          user: user_payload(current_user)
        }, status: :ok
      end

      def update
        if current_user.update(profile_params)
          render json: { message: "Perfil atualizado com sucesso", user: user_payload(current_user) }, status: :ok
        else
          render json: { errors: current_user.errors.full_messages }, status: :unprocessable_entity
        end
      end

      def change_password
        if current_user.authenticate(params[:current_password])
          if current_user.update(password: params[:password], password_confirmation: params[:password_confirmation])
            current_user.device_sessions.where.not(id: current_device_session.id).where(revoked_at: nil).find_each(&:revoke!)
            Audit::RecordEvent.call(action: "auth.password_changed", user: current_user, request: request)
            render json: { message: "Palavra-passe alterada com sucesso" }, status: :ok
          else
            render json: { errors: current_user.errors.full_messages }, status: :unprocessable_entity
          end
        else
          render json: { error: "Palavra-passe atual incorreta" }, status: :unauthorized
        end
      end

      private

      def profile_params
        params.require(:user).permit(:full_name, :phone, :avatar)
      end

      def user_payload(user)
        {
          id: user.id,
          full_name: user.full_name,
          email: user.email,
          role: user.role,
          phone: user.phone,
          status: user.status,
          created_at: user.created_at,
          avatar_url: user.avatar.attached? ? url_for(user.avatar) : nil
        }
      end
    end
  end
end
