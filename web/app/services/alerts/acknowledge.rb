module Alerts
  # "I am dealing with it." The first person to say so is the one recorded.
  class Acknowledge
    def self.call(alert, user)
      Alert.transaction do
        # One statement, so two people cannot both be recorded.
        first = Alert.where(id: alert.id, acknowledged_at: nil)
          .update_all(acknowledged_at: Time.current, acknowledged_by_id: user.id, updated_at: Time.current)
        next if first.zero?

        AuditLog.record!(action: "alert.acknowledged", subject: alert, actor: user)
        Alerts.changed
      end
    end
  end
end
