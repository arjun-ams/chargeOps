# A change the AI asked for. Nothing happens until a person approves it.
class PendingAction < ApplicationRecord
  STATUSES = %w[ pending approved declined expired ].freeze
  LIFETIME = 5.minutes

  belongs_to :charger
  belongs_to :requested_by, class_name: "User"
  belongs_to :approved_by, class_name: "User", optional: true
  belongs_to :command, optional: true

  validates :kind, inclusion: { in: %w[ reset ] }
  validates :status, inclusion: { in: STATUSES }
  validates :reason, :expires_at, presence: true

  scope :waiting, -> { where(status: "pending").where("expires_at > ?", Time.current) }

  # A request nobody answered in time counts as expired, whether or not that was saved.
  def audit_label = "##{id}"

  def current_status = status == "pending" && expires_at <= Time.current ? "expired" : status
end
