module Api
  module V1
    class AuthenticationController < ApplicationController
      skip_before_action :verify_authenticity_token

      def register
        user = User.new(user_params)

        if user.save
          render json: {
            message: "Conta criada com sucesso",
            user: user_response(user),
            token: Auth::TokenService.encode(user)
          }, status: :created
        else
          render json: { errors: user.errors.full_messages }, status: :unprocessable_entity
        end
      end

      def login
        user = User.find_by(email: params[:email].to_s.downcase)

        if user&.authenticate(params[:password])
          user.update!(last_login_at: Time.current)
          render json: {
            message: "Autenticação realizada com sucesso",
            user: user_response(user),
            token: Auth::TokenService.encode(user)
          }, status: :ok
        else
          render json: { error: "Credenciais inválidas" }, status: :unauthorized
        end
      end

      private

      def user_params
        params.require(:user).permit(:full_name, :email, :password, :password_confirmation, :phone)
      end

      def user_response(user)
        {
          id: user.id,
          full_name: user.full_name,
          email: user.email,
          role: user.role,
          phone: user.phone,
          status: user.status,
          created_at: user.created_at
        }
      end

    end
  end
end
