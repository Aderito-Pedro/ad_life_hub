class ServiceRequest < ApplicationRecord
  class InvalidTransitionError < StandardError; end

  belongs_to :customer, class_name: "User"
  belongs_to :service_provider_profile
  belongs_to :service_category
  has_one :payment, as: :payable, dependent: :destroy
  has_one :review, as: :reviewable, dependent: :destroy

  validates :description, presence: true
  validates :address, presence: true
  validates :scheduled_at, presence: true
  # Enquanto pending o prestador ainda não definiu preço, e rejected/cancelled
  # nunca chegam a ter um — só é obrigatório a partir de confirmed (inclusive).
  validates :quoted_price, presence: true, numericality: { greater_than_or_equal_to: 0 },
                            if: -> { confirmed? || in_progress? || completed? }

  enum :status, {
    pending: "pending",
    confirmed: "confirmed",
    in_progress: "in_progress",
    completed: "completed",
    rejected: "rejected",
    cancelled: "cancelled"
  }, default: :pending

  enum :payment_status, {
    unpaid: "unpaid",
    paid: "paid",
    failed: "failed",
    refunded: "refunded"
  }, default: :unpaid, prefix: :payment

  before_validation :set_defaults

  # A avaliação (Review#reviewable) aponta para a ServiceRequest, não para o
  # prestador — mas quem guarda a média é o prestador. Delega para lá; é o
  # mesmo mecanismo genérico que o Review usa (`reviewable.recalculate_rating!`).
  def recalculate_rating!
    service_provider_profile.recalculate_rating!
  end

  # Interface comum a qualquer "payable" (ver Payment#payable).
  def payment_amount
    quoted_price.to_f
  end

  def billing_user_id
    customer_id
  end

  def billing_user
    customer
  end

  def mark_paid!
    update!(payment_status: "paid")
  end

  def mark_refunded!
    update!(payment_status: "refunded")
  end

  # RN-SERV-02: só o prestador visado aceita ou recusa, e só enquanto pending
  # (verificado aqui, não só na policy — para nunca reabrir uma solicitação
  # já concluída ou cancelada por engano).
  def confirm!(quoted_price:)
    raise InvalidTransitionError, "Só é possível aceitar uma solicitação pendente" unless pending?

    update!(status: "confirmed", quoted_price: quoted_price)
  end

  def reject!
    raise InvalidTransitionError, "Só é possível recusar uma solicitação pendente" unless pending?

    update!(status: "rejected")
  end

  def start!
    raise InvalidTransitionError, "Só é possível iniciar uma solicitação confirmada" unless confirmed?

    update!(status: "in_progress")
  end

  def complete!
    raise InvalidTransitionError, "Só é possível concluir uma solicitação em curso" unless in_progress?

    update!(status: "completed")
  end

  # RN-SERV-03: o cliente só pode cancelar antes do trabalho começar.
  def cancellable?
    pending? || confirmed?
  end

  def cancel!
    raise InvalidTransitionError, "Já não é possível cancelar esta solicitação" unless cancellable?

    update!(status: "cancelled")
  end

  private

  def set_defaults
    self.status ||= "pending"
    self.payment_status ||= "unpaid"
  end
end
