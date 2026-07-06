class MakePaymentsPayablePolymorphic < ActiveRecord::Migration[8.1]
  # payments.order_id vira payments.payable_type/payable_id, para o mesmo
  # pagamento poder pertencer a uma Order (Marketplace) ou a um ServiceRequest
  # (Serviços Domésticos). Reversível: o `down` reconstrói order_id a partir
  # dos registos cujo payable_type é "Order" (não há como recuperar um
  # payable_id que não seja de Order, mas nunca deveria ter havido nenhum
  # antes desta migração correr).
  def up
    add_column :payments, :payable_type, :string
    add_column :payments, :payable_id, :bigint

    execute "UPDATE payments SET payable_type = 'Order', payable_id = order_id"

    change_column_null :payments, :payable_type, false
    change_column_null :payments, :payable_id, false

    remove_foreign_key :payments, :orders
    remove_index :payments, name: "index_payments_on_order_id"
    remove_column :payments, :order_id

    add_index :payments, [ :payable_type, :payable_id ], unique: true, name: "index_payments_on_payable"
  end

  def down
    add_column :payments, :order_id, :bigint

    execute "UPDATE payments SET order_id = payable_id WHERE payable_type = 'Order'"

    change_column_null :payments, :order_id, false
    add_foreign_key :payments, :orders
    add_index :payments, :order_id, unique: true, name: "index_payments_on_order_id"

    remove_index :payments, name: "index_payments_on_payable"
    remove_column :payments, :payable_type
    remove_column :payments, :payable_id
  end
end
