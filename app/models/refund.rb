class Refund < ApplicationRecord
  belongs_to :payment
  belongs_to :processed_by, class_name: "User"

  validates :amount, numericality: { greater_than: 0 }
  validates :status, presence: true

  enum :status, {
    completed: "completed",
    failed: "failed"
  }, default: :completed

  validate :amount_matches_payment

  private

  def amount_matches_payment
    return if payment.blank? || amount.blank?

    errors.add(:amount, "deve ser igual ao valor pago") if amount != payment.amount
  end
end
