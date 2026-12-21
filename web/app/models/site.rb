class Site < ApplicationRecord
  has_one :tariff, dependent: :destroy, inverse_of: :site
  has_many :chargers, dependent: :restrict_with_error

  accepts_nested_attributes_for :tariff, update_only: true

  normalizes :name, with: ->(name) { name.strip }

  validates :name, presence: true, uniqueness: { case_sensitive: false }
  validates :address, presence: true
  validates :tariff, presence: true
  validates :power_limit_w, numericality: { only_integer: true, greater_than: 0 }, allow_nil: true

  def audit_label = name
end
