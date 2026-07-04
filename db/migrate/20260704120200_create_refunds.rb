class CreateRefunds < ActiveRecord::Migration[8.1]
  def change
    create_table :refunds do |t|
      t.references :payment, null: false, foreign_key: true, index: { unique: true }
      t.references :processed_by, null: false, foreign_key: { to_table: :users }
      t.decimal :amount, precision: 12, scale: 2, null: false
      t.text :reason
      t.string :status, null: false, default: "completed"
      t.string :gateway_reference

      t.timestamps
    end
  end
end
