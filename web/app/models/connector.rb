class Connector < ApplicationRecord
  belongs_to :charger
  has_many :charging_sessions, dependent: :restrict_with_error
  has_many :charger_events, dependent: :restrict_with_error

  validates :number, numericality: { only_integer: true, greater_than: 0 }, uniqueness: { scope: :charger_id }
  validates :number, numericality: { less_than_or_equal_to: Charger::MAX_CONNECTORS, message: "cannot be above #{Charger::MAX_CONNECTORS}" }, on: :create
  validates :status, inclusion: { in: Ocpp::STATUSES }

  def audit_label = "#{number} on #{charger.identity}"
end
