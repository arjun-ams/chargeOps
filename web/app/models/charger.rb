class Charger < ApplicationRecord
  MAX_CONNECTORS = 4

  belongs_to :site
  has_many :connectors, -> { order(:number) }, dependent: :destroy, inverse_of: :charger
  has_many :charger_events, -> { order(:occurred_at) }, dependent: :restrict_with_error, inverse_of: :charger

  # Stores only a hash of the login password.
  has_secure_password

  normalizes :identity, with: ->(identity) { identity.strip.upcase }

  validates :identity, presence: true, uniqueness: true,
    format: { with: /\A[A-Z0-9_-]+\z/, message: "may use letters, numbers, - and _ only", allow_blank: true }
  validates :max_power_w, numericality: { only_integer: true, greater_than: 0 }
  validates :status, inclusion: { in: Ocpp::STATUSES }

  # The gateway checks logins against a copy in Redis.
  after_commit :copy_logins, if: -> { destroyed? || saved_change_to_identity? || saved_change_to_password_digest? }

  def max_power_kw
    return unless max_power_w

    kw = max_power_w / 1000.0
    kw == kw.to_i ? kw.to_i : kw
  end

  def max_power_kw=(value)
    self.max_power_w = value.blank? ? nil : (BigDecimal(value.to_s) * 1000).round
  rescue ArgumentError
    self.max_power_w = nil
  end

  # What matters most first: one faulted or busy plug decides what the charger shows.
  SHOWN_FIRST = %w[ Faulted Charging SuspendedEV SuspendedEVSE Finishing Preparing Reserved Available Unavailable ].freeze

  # A charger that is not connected shows as offline, whatever it last reported.
  # Load connectors first.
  def display_status
    return "Offline" unless online?
    return "Faulted" if status == "Faulted"

    connectors.map(&:status).min_by { |plug| SHOWN_FIRST.index(plug) } || status
  end

  def audit_label = identity

  private

  def copy_logins = Gateway::SyncChargers.call
end
