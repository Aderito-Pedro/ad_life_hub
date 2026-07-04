class PaymentTransaction < ApplicationRecord
  belongs_to :payment

  validates :provider, presence: true
  validates :reference, presence: true, uniqueness: { scope: :provider }
  validates :status, presence: true
  validates :amount, numericality: { greater_than_or_equal_to: 0 }
  validates :currency, presence: true

  enum :status, {
    pending: "pending",
    approved: "approved",
    failed: "failed"
  }, default: :pending
end
