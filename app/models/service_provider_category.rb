class ServiceProviderCategory < ApplicationRecord
  belongs_to :service_provider_profile
  belongs_to :service_category

  validates :service_provider_profile_id, uniqueness: { scope: :service_category_id }
end
