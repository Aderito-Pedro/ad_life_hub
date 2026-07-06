class Payment < ApplicationRecord
  belongs_to :payable, polymorphic: true
  has_many :payment_transactions, dependent: :destroy
  has_one :refund, dependent: :destroy

  validates :provider, presence: true
  validates :amount, numericality: { greater_than_or_equal_to: 0 }
  validates :currency, presence: true
  validates :status, presence: true
  validates :payable_id, uniqueness: { scope: :payable_type }

  enum :status, {
    pending: "pending",
    approved: "approved",
    failed: "failed",
    refunded: "refunded"
  }, default: :pending

  before_validation :set_defaults

  # Uma nova tentativa só é permitida enquanto o pagamento não estiver
  # aprovado ou já reembolsado (RN04).
  def retryable?
    pending? || failed?
  end

  def refundable?
    approved? && refund.blank? && approved_at.present? && approved_at >= 30.days.ago
  end

  private

  def set_defaults
    self.provider ||= "gateway"
    self.status ||= "pending"
    self.currency ||= "AOA"
    self.amount ||= payable&.payment_amount
  end
end
