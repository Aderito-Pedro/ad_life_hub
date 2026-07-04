class CreateUsers < ActiveRecord::Migration[8.1]
  def change
    create_table :users do |t|
      t.string :full_name, null: false
      t.string :email, null: false
      t.string :role, null: false, default: "customer"
      t.string :password_digest, null: false
      t.string :phone
      t.string :status, null: false, default: "active"
      t.datetime :last_login_at
      t.datetime :deleted_at
      t.timestamps
    end

    add_index :users, :email, unique: true
    add_index :users, :role
    add_index :users, :status
    add_index :users, :deleted_at
    add_check_constraint :users, "char_length(full_name) >= 2", name: "users_full_name_min_length"
    add_check_constraint :users, "email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$'", name: "users_email_format"
  end
end
