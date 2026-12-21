# One meter reading during a charge.
class MeterValue < ApplicationRecord
  belongs_to :charging_session

  validates :measured_at, presence: true
  validates :energy_wh, numericality: { only_integer: true }
end
