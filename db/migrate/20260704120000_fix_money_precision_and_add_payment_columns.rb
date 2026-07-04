class FixMoneyPrecisionAndAddPaymentColumns < ActiveRecord::Migration[8.1]
  def up
    execute "UPDATE payments SET amount = 0 WHERE amount IS NULL"
    execute "UPDATE payments SET currency = 'AOA' WHERE currency IS NULL"
    execute "UPDATE payments SET provider = 'gateway' WHERE provider IS NULL"
    execute "UPDATE payments SET status = 'pending' WHERE status IS NULL"
    execute "UPDATE orders SET total_amount = 0 WHERE total_amount IS NULL"
    execute "UPDATE orders SET delivery_fee = 0 WHERE delivery_fee IS NULL"
    execute "UPDATE order_items SET unit_price = 0 WHERE unit_price IS NULL"
    execute "UPDATE order_items SET subtotal = 0 WHERE subtotal IS NULL"
    execute "UPDATE order_items SET quantity = 1 WHERE quantity IS NULL"

    change_column :payments, :amount, :decimal, precision: 12, scale: 2, null: false
    change_column :payments, :currency, :string, null: false, default: "AOA"
    change_column :payments, :provider, :string, null: false, default: "gateway"
    change_column :payments, :status, :string, null: false, default: "pending"
    add_column :payments, :approved_at, :datetime

    change_column :orders, :total_amount, :decimal, precision: 12, scale: 2, null: false, default: 0
    change_column :orders, :delivery_fee, :decimal, precision: 12, scale: 2, null: false, default: 0

    change_column :order_items, :unit_price, :decimal, precision: 12, scale: 2, null: false
    change_column :order_items, :subtotal, :decimal, precision: 12, scale: 2, null: false
    change_column :order_items, :quantity, :integer, null: false, default: 1
  end

  def down
    change_column :payments, :amount, :decimal
    change_column :payments, :currency, :string
    change_column :payments, :provider, :string
    change_column :payments, :status, :string
    remove_column :payments, :approved_at

    change_column :orders, :total_amount, :decimal
    change_column :orders, :delivery_fee, :decimal

    change_column :order_items, :unit_price, :decimal
    change_column :order_items, :subtotal, :decimal
    change_column :order_items, :quantity, :integer
  end
end
