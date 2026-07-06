class CreateServiceRequests < ActiveRecord::Migration[8.1]
  def change
    create_table :service_requests do |t|
      t.references :customer, null: false, foreign_key: { to_table: :users }
      t.references :service_provider_profile, null: false, foreign_key: true
      t.references :service_category, null: false, foreign_key: true
      t.text :description, null: false
      t.text :address, null: false
      t.datetime :scheduled_at, null: false
      t.decimal :quoted_price, precision: 12, scale: 2
      t.string :status, null: false, default: "pending"
      t.string :payment_status, null: false, default: "unpaid"

      t.timestamps
    end

    add_index :service_requests, :status
  end
end
