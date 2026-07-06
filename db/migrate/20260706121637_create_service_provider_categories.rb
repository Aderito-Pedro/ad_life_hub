class CreateServiceProviderCategories < ActiveRecord::Migration[8.1]
  def change
    create_table :service_provider_categories do |t|
      t.references :service_provider_profile, null: false, foreign_key: true, index: { name: "index_provider_categories_on_provider_id" }
      t.references :service_category, null: false, foreign_key: true, index: { name: "index_provider_categories_on_category_id" }

      t.timestamps
    end

    add_index :service_provider_categories, [ :service_provider_profile_id, :service_category_id ],
              unique: true, name: "index_provider_categories_uniqueness"
  end
end
