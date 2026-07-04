class AddProductsAndFavoritesAndCartItems < ActiveRecord::Migration[8.1]
  def up
    unless table_exists?(:products)
      create_table :products do |t|
        t.string :name, null: false
        t.string :slug, null: false
        t.text :description
        t.decimal :price, precision: 10, scale: 2, null: false, default: 0
        t.integer :stock_quantity, null: false, default: 0
        t.references :category, null: false, foreign_key: true
        t.boolean :active, default: true, null: false
        t.boolean :published, default: false, null: false
        t.timestamps
      end

      add_index :products, :slug, unique: true
      add_index :products, :published
      add_index :products, :active
    end

    unless table_exists?(:favorites)
      create_table :favorites do |t|
        t.references :user, null: false, foreign_key: true
        t.references :product, null: false, foreign_key: true
        t.timestamps
      end

      add_index :favorites, [ :user_id, :product_id ], unique: true
    end

    unless table_exists?(:cart_items)
      create_table :cart_items do |t|
        t.references :user, null: false, foreign_key: true
        t.references :product, null: false, foreign_key: true
        t.integer :quantity, null: false, default: 1
        t.timestamps
      end

      add_index :cart_items, [ :user_id, :product_id ], unique: true
    end
  end

  def down
    drop_table :cart_items, if_exists: true
    drop_table :favorites, if_exists: true
    drop_table :products, if_exists: true
  end
end
