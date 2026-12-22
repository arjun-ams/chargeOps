# Something we ask a charger to do. Load charger before showing its label.
class Command < ApplicationRecord
  # Our kind => the OCPP message and the words for it.
  KINDS = {
    "remote_start" => [ "RemoteStartTransaction", "Start charging" ],
    "remote_stop" => [ "RemoteStopTransaction", "Stop charging" ],
    "reset" => [ "Reset", "Restart charger" ],
    "unlock_connector" => [ "UnlockConnector", "Unlock plug" ]
  }.freeze
  STATUSES = %w[ sending accepted rejected timed_out ].freeze
  TIMEOUT = 30.seconds

  belongs_to :charger
  belongs_to :connector, optional: true
  belongs_to :charging_session, optional: true
  belongs_to :requested_by, class_name: "User"

  validates :kind, inclusion: { in: KINDS.keys }
  validates :status, inclusion: { in: STATUSES }

  def action = KINDS.fetch(kind).first
  def label = KINDS.fetch(kind).last
  def audit_label = "#{label} on #{charger.identity}"
end
