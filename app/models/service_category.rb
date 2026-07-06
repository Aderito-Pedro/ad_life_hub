class ServiceCategory < ApplicationRecord
  has_many :service_provider_categories, dependent: :restrict_with_error
  has_many :service_provider_profiles, through: :service_provider_categories
  has_many :service_requests, dependent: :restrict_with_error

  validates :name, presence: true, uniqueness: { case_sensitive: false }
  validates :slug, presence: true, uniqueness: { case_sensitive: false }

  scope :active, -> { where(active: true) }

  before_validation :normalize_slug
  before_validation :default_active_state

  private

  def normalize_slug
    self.slug = slug.to_s.parameterize.presence || name.to_s.parameterize if slug.blank? && name.present?
  end

  def default_active_state
    self.active = true if active.nil?
  end
end
