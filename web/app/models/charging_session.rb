# One car, one charge. Its id is the OCPP transaction ID.
# Not called Session, which belongs to Rails login.
class ChargingSession < ApplicationRecord
  STATUSES = %w[ active completed rejected ].freeze

  belongs_to :connector
  belongs_to :customer, optional: true
  has_one :bill, dependent: :restrict_with_error, inverse_of: :charging_session
  has_many :meter_values, -> { order(:measured_at) }, dependent: :restrict_with_error, inverse_of: :charging_session

  validates :status, inclusion: { in: STATUSES }
  validates :id_tag_code, :started_at, :energy_increased_at, presence: true
  validates :start_wh, :latest_wh, :rate_paise_per_kwh, :session_fee_paise, numericality: { only_integer: true }
end
