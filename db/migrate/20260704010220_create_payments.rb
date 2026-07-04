class CreatePayments < ActiveRecord::Migration[8.1]
  def change
    create_table :payments do |t|
      t.references :order, null: false, foreign_key: true
      t.string :provider
      t.string :status
      t.string :gateway_reference
      t.decimal :amount
      t.string :currency
      t.text :metadata

      t.timestamps
    end
  end
end
