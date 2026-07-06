class Review < ApplicationRecord
  belongs_to :user
  belongs_to :reviewable, polymorphic: true

  validates :rating, presence: true, inclusion: { in: 1..5 }
  validates :user_id, uniqueness: { scope: [ :reviewable_type, :reviewable_id ] }

  after_create :recalculate_reviewable_rating
  after_destroy :recalculate_reviewable_rating

  private

  # Genérico de propósito: hoje só ServiceProviderProfile implementa
  # #recalculate_rating!, mas Review não deve saber isso — quando o
  # Marketplace precisar de avaliações de produtos, basta o Product
  # implementar o mesmo método.
  def recalculate_reviewable_rating
    reviewable.recalculate_rating! if reviewable.respond_to?(:recalculate_rating!)
  end
end
