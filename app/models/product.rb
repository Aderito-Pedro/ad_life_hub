class Product < ApplicationRecord
  include ImageAttachmentValidator

  belongs_to :category
  has_many :favorites, dependent: :destroy
  has_many :cart_items, dependent: :destroy
  has_one_attached :image

  validates :name, presence: true, length: { minimum: 2, maximum: 120 }
  validates :slug, presence: true, uniqueness: { case_sensitive: false }
  validates :price, numericality: { greater_than_or_equal_to: 0 }
  validates :stock_quantity, numericality: { greater_than_or_equal_to: 0 }

  scope :published, -> { where(published: true, active: true) }
  scope :by_category, ->(category_id) { where(category_id: category_id) if category_id.present? }

  before_validation :normalize_slug
  before_validation :default_publication_state

  private

  def normalize_slug
    self.slug = slug.to_s.parameterize.presence || name.to_s.parameterize if slug.blank? && name.present?
  end

  def default_publication_state
    self.published = true if published.nil?
    self.active = true if active.nil?
  end
end
