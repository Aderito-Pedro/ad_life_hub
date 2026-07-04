class DeviceSession < ApplicationRecord
  belongs_to :user

  scope :usable, -> { where(revoked_at: nil).where("refresh_token_expires_at > ?", Time.current) }

  def revoked?
    revoked_at.present?
  end

  def refresh_token_expired?
    refresh_token_expires_at.nil? || refresh_token_expires_at.past?
  end

  def usable?
    !revoked? && !refresh_token_expired?
  end

  def revoke!
    update!(revoked_at: Time.current, active: false)
  end
end
