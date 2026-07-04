class Payment < ApplicationRecord
  belongs_to :order

  validates :provider, presence: true
  validates :amount, numericality: { greater_than_or_equal_to: 0 }
  validates :currency, presence: true
  validates :status, presence: true

  enum :status, {
    pending: "pending",
    approved: "approved",
    failed: "failed",
    refunded: "refunded"
  }, default: :pending

  before_validation :set_defaults

  private

  def set_defaults
    self.provider ||= "gateway"
    self.status ||= "pending"
    self.currency ||= "AOA"
    self.amount ||= order&.total_amount.to_f
  end
end
