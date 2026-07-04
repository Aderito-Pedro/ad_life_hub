module Api
  module V1
    class SessionsController < ApplicationController
      include Authenticable

      def index
        sessions = current_user.device_sessions.where(revoked_at: nil).order(last_seen_at: :desc)
        render json: { sessions: sessions.map { |session| session_payload(session) } }, status: :ok
      end

      def destroy
        session = current_user.device_sessions.find(params[:id])
        session.revoke!

        render json: { message: "Sessão terminada com sucesso" }, status: :ok
      rescue ActiveRecord::RecordNotFound
        render json: { error: "Sessão não encontrada" }, status: :not_found
      end

      private

      def session_payload(session)
        {
          id: session.id,
          device_name: session.device_name,
          device_type: session.device_type,
          os_version: session.os_version,
          app_version: session.app_version,
          current: session.id == current_device_session.id,
          last_seen_at: session.last_seen_at,
          created_at: session.created_at
        }
      end
    end
  end
end
