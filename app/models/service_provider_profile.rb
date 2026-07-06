class ServiceProviderProfile < ApplicationRecord
  belongs_to :user
  has_many :service_provider_categories, dependent: :destroy
  has_many :service_categories, through: :service_provider_categories
  has_many :service_requests, dependent: :restrict_with_error
  # A avaliação pertence à ServiceRequest (uma por solicitação — RN-SERV-04),
  # não ao prestador diretamente; isto só agrega as avaliações de todas as
  # suas solicitações para o cálculo da média.
  has_many :reviews, through: :service_requests, source: :review

  validates :user_id, uniqueness: true
  validates :base_price, numericality: { greater_than_or_equal_to: 0 }

  enum :status, {
    pending_review: "pending_review",
    approved: "approved",
    rejected: "rejected",
    suspended: "suspended"
  }, default: :pending_review

  scope :visible, -> { where(status: "approved") }

  before_validation :set_defaults

  # RN-SERV-04 (auto-registo): qualquer utilizador autenticado pode candidatar-se
  # a prestador (perfil fica pending_review); só passa a poder receber
  # solicitações, e o seu `role` só muda para `service_provider`, depois de a
  # equipa aprovar — ver #approve!.
  def approve!
    transaction do
      update!(status: "approved")
      user.update!(role: "service_provider")
    end
  end

  def reject!
    update!(status: "rejected")
  end

  # RN-SERV-05: recalculada sempre que uma avaliação nova é criada.
  def recalculate_rating!
    update!(
      reviews_count: reviews.count,
      average_rating: reviews.average(:rating)&.round(2) || 0
    )
  end

  private

  def set_defaults
    self.status ||= "pending_review"
    self.average_rating ||= 0
    self.reviews_count ||= 0
    self.base_price ||= 0
  end
end
