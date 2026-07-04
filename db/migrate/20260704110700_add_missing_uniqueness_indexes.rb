class AddMissingUniquenessIndexes < ActiveRecord::Migration[8.1]
  def change
    add_index :categories, :name, unique: true, if_not_exists: true
    add_index :categories, :slug, unique: true, if_not_exists: true
    add_index :deliveries, :tracking_code, unique: true, if_not_exists: true

    remove_index :payments, :order_id, if_exists: true
    add_index :payments, :order_id, unique: true, if_not_exists: true
  end
end
