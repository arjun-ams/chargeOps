class Connector < ApplicationRecord
  belongs_to :charger

  validates :number, numericality: { only_integer: true, greater_than: 0 }, uniqueness: { scope: :charger_id }
  validates :status, inclusion: { in: Ocpp::STATUSES }
end
