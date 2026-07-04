module Auth
  class RefreshTokenService
    TTL = 30.days

    class << self
      # Cria (ou reutiliza, num novo login) uma DeviceSession e emite um par
      # access_token / refresh_token. O refresh_token só existe em claro na
      # resposta; apenas o digest fica persistido.
      def issue(user:, device_attributes: {})
        raw_token = SecureRandom.urlsafe_base64(48)

        device_session = user.device_sessions.create!(
          device_attributes.merge(
            active: true,
            revoked_at: nil,
            refresh_token_digest: digest(raw_token),
            refresh_token_expires_at: TTL.from_now,
            last_seen_at: Time.current
          )
        )

        access_token = TokenService.encode(user, device_session)

        { access_token: access_token, refresh_token: raw_token, device_session: device_session }
      end

      # Troca um refresh_token válido por um novo access_token, rodando
      # (rotacionando) o próprio refresh_token para limitar reutilização.
      def rotate(raw_token)
        device_session = DeviceSession.usable.find_by(refresh_token_digest: digest(raw_token))
        return nil unless device_session

        new_raw_token = SecureRandom.urlsafe_base64(48)
        device_session.update!(
          refresh_token_digest: digest(new_raw_token),
          refresh_token_expires_at: TTL.from_now,
          last_seen_at: Time.current
        )

        access_token = TokenService.encode(device_session.user, device_session)

        { access_token: access_token, refresh_token: new_raw_token, device_session: device_session }
      end

      def digest(raw_token)
        Digest::SHA256.hexdigest(raw_token)
      end
    end
  end
end
