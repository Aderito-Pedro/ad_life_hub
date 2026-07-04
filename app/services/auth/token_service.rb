module Auth
  class TokenService
    ACCESS_TOKEN_TTL = 30.minutes

    class << self
      def encode(user, device_session)
        payload = {
          sub: user.id,
          sid: device_session.id,
          role: user.role,
          exp: ACCESS_TOKEN_TTL.from_now.to_i
        }

        JWT.encode(payload, secret_key, "HS256")
      end

      def decode(token)
        JWT.decode(token, secret_key, true, algorithm: "HS256").first
      rescue JWT::DecodeError, JWT::VerificationError
        nil
      end

      private

      # Segredo dedicado ao JWT, independente do secret_key_base usado para
      # cookies/CSRF. Pode ser configurado via credentials/ENV; caso contrário,
      # é derivado do secret_key_base por HMAC (função de sentido único), para
      # que uma fuga do segredo do JWT nunca exponha o secret_key_base.
      def secret_key
        Rails.application.credentials.dig(:jwt, :secret) ||
          ENV["JWT_SECRET"] ||
          OpenSSL::HMAC.hexdigest("SHA256", Rails.application.secret_key_base, "lifehub-jwt-v1")
      end
    end
  end
end
