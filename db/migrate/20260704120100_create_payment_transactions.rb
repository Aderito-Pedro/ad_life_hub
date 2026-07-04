class CreatePaymentTransactions < ActiveRecord::Migration[8.1]
  def change
    create_table :payment_transactions do |t|
      t.references :payment, null: false, foreign_key: true
      t.string :provider, null: false
      t.string :reference, null: false
      t.string :status, null: false, default: "pending"
      t.decimal :amount, precision: 12, scale: 2, null: false
      t.string :currency, null: false, default: "AOA"
      t.jsonb :raw_response, null: false, default: {}
      t.text :failure_reason

      t.timestamps
    end

    add_index :payment_transactions, [ :provider, :reference ], unique: true
    add_index :payment_transactions, :status
  end
end
