module Api
  module V1
    class AuthenticationController < ApplicationController
      skip_before_action :verify_authenticity_token

      def register
        user = User.new(user_params)

        if user.save
          Audit::RecordEvent.call(action: "auth.register", user: user, request: request)
          render json: auth_payload(user, message: "Conta criada com sucesso"), status: :created
        else
          render json: { errors: user.errors.full_messages }, status: :unprocessable_entity
        end
      end

      def login
        user = User.find_by(email: params[:email].to_s.downcase)

        unless user&.authenticate(params[:password])
          Audit::RecordEvent.call(action: "auth.login_failed", metadata: { email: params[:email].to_s.downcase }, request: request)
          return render json: { error: "Credenciais inválidas" }, status: :unauthorized
        end

        unless user.usable?
          Audit::RecordEvent.call(action: "auth.login_blocked", user: user, request: request)
          return render json: { error: "Conta inativa, suspensa ou eliminada" }, status: :forbidden
        end

        user.update!(last_login_at: Time.current)
        Audit::RecordEvent.call(action: "auth.login", user: user, request: request)
        render json: auth_payload(user), status: :ok
      end

      def refresh
        result = Auth::RefreshTokenService.rotate(params[:refresh_token].to_s)
        return render json: { error: "Refresh token inválido ou expirado" }, status: :unauthorized unless result

        render json: {
          token: result[:access_token],
          refresh_token: result[:refresh_token]
        }, status: :ok
      end

      def logout
        payload = Auth::TokenService.decode(request.headers["Authorization"].to_s.split.last)
        device_session = payload && DeviceSession.find_by(id: payload["sid"])
        device_session&.revoke!

        Audit::RecordEvent.call(action: "auth.logout", user: device_session&.user, request: request)
        render json: { message: "Sessão terminada com sucesso" }, status: :ok
      end

      private

      def user_params
        params.require(:user).permit(:full_name, :email, :password, :password_confirmation, :phone)
      end

      def auth_payload(user, message: "Autenticação realizada com sucesso")
        issued = Auth::RefreshTokenService.issue(user: user, device_attributes: device_attributes)

        {
          message: message,
          user: user_response(user),
          token: issued[:access_token],
          refresh_token: issued[:refresh_token]
        }
      end

      def device_attributes
        {
          device_name: params[:device_name],
          device_type: params[:device_type],
          os_version: params[:os_version],
          app_version: params[:app_version],
          push_token: params[:push_token],
          ip_address: request.remote_ip,
          user_agent: request.user_agent
        }
      end

      def user_response(user)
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
