# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_07_06_121639) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "active_storage_attachments", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.bigint "record_id", null: false
    t.string "record_type", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.string "content_type"
    t.datetime "created_at", null: false
    t.string "filename", null: false
    t.string "key", null: false
    t.text "metadata"
    t.string "service_name", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "audit_logs", force: :cascade do |t|
    t.string "action", null: false
    t.bigint "auditable_id"
    t.string "auditable_type"
    t.datetime "created_at", null: false
    t.string "ip_address"
    t.jsonb "metadata", default: {}, null: false
    t.string "user_agent"
    t.bigint "user_id"
    t.index ["action"], name: "index_audit_logs_on_action"
    t.index ["auditable_type", "auditable_id"], name: "index_audit_logs_on_auditable_type_and_auditable_id"
    t.index ["created_at"], name: "index_audit_logs_on_created_at"
    t.index ["user_id"], name: "index_audit_logs_on_user_id"
  end

  create_table "cart_items", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "product_id", null: false
    t.integer "quantity", default: 1, null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["product_id"], name: "index_cart_items_on_product_id"
    t.index ["user_id", "product_id"], name: "index_cart_items_on_user_id_and_product_id", unique: true
    t.index ["user_id"], name: "index_cart_items_on_user_id"
  end

  create_table "categories", force: :cascade do |t|
    t.boolean "active"
    t.datetime "created_at", null: false
    t.text "description"
    t.string "name"
    t.string "slug"
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_categories_on_name", unique: true
    t.index ["slug"], name: "index_categories_on_slug", unique: true
  end

  create_table "deliveries", force: :cascade do |t|
    t.string "courier_name"
    t.datetime "created_at", null: false
    t.date "delivery_date"
    t.bigint "order_id", null: false
    t.string "status"
    t.string "tracking_code"
    t.datetime "updated_at", null: false
    t.index ["order_id"], name: "index_deliveries_on_order_id"
    t.index ["tracking_code"], name: "index_deliveries_on_tracking_code", unique: true
  end

  create_table "device_sessions", force: :cascade do |t|
    t.boolean "active"
    t.string "app_version"
    t.datetime "created_at", null: false
    t.string "device_name"
    t.string "device_type"
    t.string "ip_address"
    t.datetime "last_seen_at"
    t.string "os_version"
    t.boolean "push_enabled"
    t.string "push_token"
    t.string "refresh_token_digest"
    t.datetime "refresh_token_expires_at"
    t.datetime "revoked_at"
    t.datetime "updated_at", null: false
    t.text "user_agent"
    t.bigint "user_id", null: false
    t.index ["refresh_token_digest"], name: "index_device_sessions_on_refresh_token_digest", unique: true
    t.index ["user_id"], name: "index_device_sessions_on_user_id"
  end

  create_table "favorites", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "product_id", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["product_id"], name: "index_favorites_on_product_id"
    t.index ["user_id", "product_id"], name: "index_favorites_on_user_id_and_product_id", unique: true
    t.index ["user_id"], name: "index_favorites_on_user_id"
  end

  create_table "order_items", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "order_id", null: false
    t.bigint "product_id", null: false
    t.integer "quantity", default: 1, null: false
    t.decimal "subtotal", precision: 12, scale: 2, null: false
    t.decimal "unit_price", precision: 12, scale: 2, null: false
    t.datetime "updated_at", null: false
    t.index ["order_id"], name: "index_order_items_on_order_id"
    t.index ["product_id"], name: "index_order_items_on_product_id"
  end

  create_table "orders", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.text "delivery_address"
    t.decimal "delivery_fee", precision: 12, scale: 2, default: "0.0", null: false
    t.text "notes"
    t.string "payment_method"
    t.string "payment_status"
    t.string "status"
    t.decimal "total_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["user_id"], name: "index_orders_on_user_id"
  end

  create_table "payment_transactions", force: :cascade do |t|
    t.decimal "amount", precision: 12, scale: 2, null: false
    t.datetime "created_at", null: false
    t.string "currency", default: "AOA", null: false
    t.text "failure_reason"
    t.bigint "payment_id", null: false
    t.string "provider", null: false
    t.jsonb "raw_response", default: {}, null: false
    t.string "reference", null: false
    t.string "status", default: "pending", null: false
    t.datetime "updated_at", null: false
    t.index ["payment_id"], name: "index_payment_transactions_on_payment_id"
    t.index ["provider", "reference"], name: "index_payment_transactions_on_provider_and_reference", unique: true
    t.index ["status"], name: "index_payment_transactions_on_status"
  end

  create_table "payments", force: :cascade do |t|
    t.decimal "amount", precision: 12, scale: 2, null: false
    t.datetime "approved_at"
    t.datetime "created_at", null: false
    t.string "currency", default: "AOA", null: false
    t.string "gateway_reference"
    t.text "metadata"
    t.bigint "payable_id", null: false
    t.string "payable_type", null: false
    t.string "provider", default: "gateway", null: false
    t.string "status", default: "pending", null: false
    t.datetime "updated_at", null: false
    t.index ["payable_type", "payable_id"], name: "index_payments_on_payable", unique: true
  end

  create_table "products", force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.bigint "category_id", null: false
    t.datetime "created_at", null: false
    t.text "description"
    t.string "name", null: false
    t.decimal "price", precision: 10, scale: 2, default: "0.0", null: false
    t.boolean "published", default: false, null: false
    t.string "slug", null: false
    t.integer "stock_quantity", default: 0, null: false
    t.datetime "updated_at", null: false
    t.index ["active"], name: "index_products_on_active"
    t.index ["category_id"], name: "index_products_on_category_id"
    t.index ["published"], name: "index_products_on_published"
    t.index ["slug"], name: "index_products_on_slug", unique: true
  end

  create_table "refunds", force: :cascade do |t|
    t.decimal "amount", precision: 12, scale: 2, null: false
    t.datetime "created_at", null: false
    t.string "gateway_reference"
    t.bigint "payment_id", null: false
    t.bigint "processed_by_id", null: false
    t.text "reason"
    t.string "status", default: "completed", null: false
    t.datetime "updated_at", null: false
    t.index ["payment_id"], name: "index_refunds_on_payment_id", unique: true
    t.index ["processed_by_id"], name: "index_refunds_on_processed_by_id"
  end

  create_table "reviews", force: :cascade do |t|
    t.text "comment"
    t.datetime "created_at", null: false
    t.integer "rating", null: false
    t.bigint "reviewable_id", null: false
    t.string "reviewable_type", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["reviewable_type", "reviewable_id"], name: "index_reviews_on_reviewable"
    t.index ["user_id", "reviewable_type", "reviewable_id"], name: "index_reviews_uniqueness", unique: true
    t.index ["user_id"], name: "index_reviews_on_user_id"
  end

  create_table "service_categories", force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.string "icon"
    t.string "name", null: false
    t.string "slug", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_service_categories_on_name", unique: true
    t.index ["slug"], name: "index_service_categories_on_slug", unique: true
  end

  create_table "service_provider_categories", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "service_category_id", null: false
    t.bigint "service_provider_profile_id", null: false
    t.datetime "updated_at", null: false
    t.index ["service_category_id"], name: "index_provider_categories_on_category_id"
    t.index ["service_provider_profile_id", "service_category_id"], name: "index_provider_categories_uniqueness", unique: true
    t.index ["service_provider_profile_id"], name: "index_provider_categories_on_provider_id"
  end

  create_table "service_provider_profiles", force: :cascade do |t|
    t.decimal "average_rating", precision: 3, scale: 2, default: "0.0", null: false
    t.decimal "base_price", precision: 12, scale: 2, default: "0.0", null: false
    t.text "bio"
    t.string "city"
    t.datetime "created_at", null: false
    t.integer "reviews_count", default: 0, null: false
    t.string "status", default: "pending_review", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["status"], name: "index_service_provider_profiles_on_status"
    t.index ["user_id"], name: "index_service_provider_profiles_on_user_id", unique: true
  end

  create_table "service_requests", force: :cascade do |t|
    t.text "address", null: false
    t.datetime "created_at", null: false
    t.bigint "customer_id", null: false
    t.text "description", null: false
    t.string "payment_status", default: "unpaid", null: false
    t.decimal "quoted_price", precision: 12, scale: 2
    t.datetime "scheduled_at", null: false
    t.bigint "service_category_id", null: false
    t.bigint "service_provider_profile_id", null: false
    t.string "status", default: "pending", null: false
    t.datetime "updated_at", null: false
    t.index ["customer_id"], name: "index_service_requests_on_customer_id"
    t.index ["service_category_id"], name: "index_service_requests_on_service_category_id"
    t.index ["service_provider_profile_id"], name: "index_service_requests_on_service_provider_profile_id"
    t.index ["status"], name: "index_service_requests_on_status"
  end

  create_table "users", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "deleted_at"
    t.string "email", null: false
    t.string "full_name", null: false
    t.datetime "last_login_at"
    t.string "password_digest", null: false
    t.string "phone"
    t.string "role", default: "customer", null: false
    t.string "status", default: "active", null: false
    t.datetime "updated_at", null: false
    t.index ["deleted_at"], name: "index_users_on_deleted_at"
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["role"], name: "index_users_on_role"
    t.index ["status"], name: "index_users_on_status"
    t.check_constraint "char_length(full_name::text) >= 2", name: "users_full_name_min_length"
    t.check_constraint "email::text ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$'::text", name: "users_email_format"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "audit_logs", "users"
  add_foreign_key "cart_items", "products"
  add_foreign_key "cart_items", "users"
  add_foreign_key "deliveries", "orders"
  add_foreign_key "device_sessions", "users"
  add_foreign_key "favorites", "products"
  add_foreign_key "favorites", "users"
  add_foreign_key "order_items", "orders"
  add_foreign_key "order_items", "products"
  add_foreign_key "orders", "users"
  add_foreign_key "payment_transactions", "payments"
  add_foreign_key "products", "categories"
  add_foreign_key "refunds", "payments"
  add_foreign_key "refunds", "users", column: "processed_by_id"
  add_foreign_key "reviews", "users"
  add_foreign_key "service_provider_categories", "service_categories"
  add_foreign_key "service_provider_categories", "service_provider_profiles"
  add_foreign_key "service_provider_profiles", "users"
  add_foreign_key "service_requests", "service_categories"
  add_foreign_key "service_requests", "service_provider_profiles"
  add_foreign_key "service_requests", "users", column: "customer_id"
end
