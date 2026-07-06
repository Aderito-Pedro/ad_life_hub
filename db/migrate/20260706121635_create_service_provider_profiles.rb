class CreateServiceProviderProfiles < ActiveRecord::Migration[8.1]
  def change
    create_table :service_provider_profiles do |t|
      t.references :user, null: false, foreign_key: true, index: { unique: true }
      t.text :bio
      t.string :city
      t.decimal :base_price, precision: 12, scale: 2, default: "0.0", null: false
      t.decimal :average_rating, precision: 3, scale: 2, default: "0.0", null: false
      t.integer :reviews_count, default: 0, null: false
      t.string :status, null: false, default: "pending_review"

      t.timestamps
    end

    add_index :service_provider_profiles, :status
  end
end
