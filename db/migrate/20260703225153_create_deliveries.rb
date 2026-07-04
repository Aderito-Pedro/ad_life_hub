class CreateDeliveries < ActiveRecord::Migration[8.1]
  def change
    create_table :deliveries do |t|
      t.references :order, null: false, foreign_key: true
      t.string :status
      t.string :tracking_code
      t.date :delivery_date
      t.string :courier_name

      t.timestamps
    end
  end
end
