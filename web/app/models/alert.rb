# A problem that needs attention. Load charger, connector and acknowledged_by before showing it.
class Alert < ApplicationRecord
  KINDS = %w[ offline fault stuck_session consumer_behind ].freeze

  belongs_to :charger, optional: true
  belongs_to :connector, optional: true
  belongs_to :charging_session, optional: true
  belongs_to :acknowledged_by, class_name: "User", optional: true

  validates :kind, inclusion: { in: KINDS }
  validates :opened_at, presence: true

  scope :open, -> { where(resolved_at: nil) }
  scope :opened_after, ->(time) { time ? where("opened_at > ?", time) : all }

  def title
    case kind
    when "offline" then "#{charger.identity} is offline"
    when "fault" then "#{charger.identity} has a fault"
    when "stuck_session" then "The charge on #{charger.identity} is not moving"
    else "The app is falling behind"
    end
  end

  def detail
    plug = "Plug #{connector.number}" if connector
    case kind
    when "offline" then "No connection from the charger."
    when "fault" then [ plug, ("Error: #{error_code}" if error_code) ].compact.join(". ").presence || "The charger reported a fault."
    when "stuck_session" then "#{plug} says Charging, but no energy has been added for 10 minutes."
    else "Charger messages are waiting to be handled."
    end
  end

  def audit_label = title
end
