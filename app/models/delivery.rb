class Delivery < ApplicationRecord
  belongs_to :order

  validates :status, presence: true
  validates :tracking_code, presence: true, uniqueness: true
end
