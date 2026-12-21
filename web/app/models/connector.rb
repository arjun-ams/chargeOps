class Connector < ApplicationRecord
  belongs_to :charger

  validates :number, numericality: { only_integer: true, greater_than: 0 }, uniqueness: { scope: :charger_id }
  validates :number, numericality: { less_than_or_equal_to: Charger::MAX_CONNECTORS, message: "cannot be above #{Charger::MAX_CONNECTORS}" }, on: :create
  validates :status, inclusion: { in: Ocpp::STATUSES }

  def audit_label = "#{number} on #{charger.identity}"
end
