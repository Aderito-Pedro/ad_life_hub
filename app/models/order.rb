class Order < ApplicationRecord
  belongs_to :user
  has_many :order_items, dependent: :destroy
  has_one :delivery, dependent: :destroy
  has_one :payment, dependent: :destroy

  validates :status, presence: true
  validates :total_amount, numericality: { greater_than_or_equal_to: 0 }

  enum :status, {
    pending: "pending",
    paid: "paid",
    shipped: "shipped",
    delivered: "delivered",
    cancelled: "cancelled"
  }, default: :pending

  enum :payment_status, {
    unpaid: "unpaid",
    payment_paid: "paid",
    failed: "failed",
    payment_refunded: "refunded"
  }, default: :unpaid

  before_validation :set_defaults

  private

  def set_defaults
    self.status ||= "pending"
    self.payment_status ||= "unpaid"
    self.total_amount ||= 0
    self.delivery_fee ||= 0
  end
end
