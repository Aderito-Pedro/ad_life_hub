class CreateOrders < ActiveRecord::Migration[8.1]
  def change
    create_table :orders do |t|
      t.references :user, null: false, foreign_key: true
      t.string :status
      t.decimal :total_amount
      t.text :delivery_address
      t.decimal :delivery_fee
      t.string :payment_status
      t.string :payment_method
      t.text :notes

      t.timestamps
    end
  end
end
