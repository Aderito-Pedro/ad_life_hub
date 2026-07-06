class User < ApplicationRecord
  include ImageAttachmentValidator

  self.image_attachment_name = :avatar

  has_secure_password
  has_many :device_sessions, dependent: :destroy
  has_many :favorites, dependent: :destroy
  has_many :cart_items, dependent: :destroy
  has_many :orders, dependent: :destroy
  has_one :service_provider_profile, dependent: :destroy
  has_many :service_requests, foreign_key: :customer_id, inverse_of: :customer, dependent: :destroy
  has_many :reviews, dependent: :destroy
  has_one_attached :avatar

  enum :role, {
    customer: "customer",
    operator: "operator",
    supervisor: "supervisor",
    admin: "admin",
    partner: "partner",
    service_provider: "service_provider"
  }, default: :customer

  enum :status, {
    active: "active",
    suspended: "suspended",
    blocked: "blocked",
    deleted: "deleted"
  }, default: :active, prefix: true

  STAFF_ROLES = %w[admin supervisor operator].freeze

  validates :email, presence: true, uniqueness: { case_sensitive: false }, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :full_name, presence: true, length: { minimum: 2, maximum: 120 }
  validates :password, length: { minimum: 8 }, allow_nil: true
  validates :password_confirmation, presence: true, if: -> { password.present? }
  validates :role, presence: true

  before_validation :normalize_email

  def usable?
    status_active? && deleted_at.nil?
  end

  def staff?
    STAFF_ROLES.include?(role)
  end

  private

  def normalize_email
    self.email = email.to_s.strip.downcase if email.present?
  end
end
