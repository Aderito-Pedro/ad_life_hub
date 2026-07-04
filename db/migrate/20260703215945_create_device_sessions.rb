class CreateDeviceSessions < ActiveRecord::Migration[8.1]
  def change
    create_table :device_sessions do |t|
      t.references :user, null: false, foreign_key: true
      t.string :device_name
      t.string :device_type
      t.string :os_version
      t.string :app_version
      t.string :ip_address
      t.text :user_agent
      t.string :push_token
      t.boolean :active
      t.datetime :last_seen_at
      t.boolean :push_enabled

      t.timestamps
    end
  end
end
