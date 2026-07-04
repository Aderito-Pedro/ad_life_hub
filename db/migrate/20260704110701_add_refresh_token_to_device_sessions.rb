class AddRefreshTokenToDeviceSessions < ActiveRecord::Migration[8.1]
  def change
    add_column :device_sessions, :refresh_token_digest, :string
    add_column :device_sessions, :refresh_token_expires_at, :datetime
    add_column :device_sessions, :revoked_at, :datetime

    add_index :device_sessions, :refresh_token_digest, unique: true, if_not_exists: true
  end
end
