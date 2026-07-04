module Auth
  class TokenService
    class << self
      def encode(user)
        payload = {
          sub: user.id,
          role: user.role,
          exp: 24.hours.from_now.to_i
        }

        JWT.encode(payload, secret_key, "HS256")
      end

      def decode(token)
        JWT.decode(token, secret_key, true, algorithm: "HS256").first
      rescue JWT::DecodeError, JWT::VerificationError
        nil
      end

      private

      def secret_key
        Rails.application.credentials.secret_key_base || Rails.application.secret_key_base
      end
    end
  end
end
