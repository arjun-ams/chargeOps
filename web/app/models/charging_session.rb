# One car, one charge. Its id is the OCPP transaction ID.
# Not called Session, which belongs to Rails login.
class ChargingSession < ApplicationRecord
  STATUSES = %w[ active completed rejected ].freeze
  REVIEW_REASONS = {
    "missing_stop" => "No stop received", "meter_went_backwards" => "Meter went backwards"
  }.freeze

  belongs_to :connector
  belongs_to :customer, optional: true
  belongs_to :reviewed_by, class_name: "User", optional: true
  has_one :bill, dependent: :restrict_with_error, inverse_of: :charging_session
  has_many :meter_values, -> { order(:measured_at) }, dependent: :restrict_with_error, inverse_of: :charging_session

  scope :awaiting_review, -> { where.not(review_reason: nil).where(reviewed_at: nil) }

  def audit_label = "##{id}"
  def awaiting_review? = review_reason.present? && reviewed_at.nil?
  def review_label = review_reason && REVIEW_REASONS.fetch(review_reason) { review_reason.humanize }

  validates :status, inclusion: { in: STATUSES }
  validates :id_tag_code, :started_at, :energy_increased_at, presence: true
  validates :start_wh, :latest_wh, :rate_paise_per_kwh, :session_fee_paise, numericality: { only_integer: true }
end
