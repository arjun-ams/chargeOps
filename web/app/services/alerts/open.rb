module Alerts
  # Raises an alert unless the same problem already has one open.
  class Open
    def self.call(kind:, charger: nil, connector: nil, charging_session: nil, error_code: nil)
      return if Alert.open.exists?(kind: kind, charger_id: charger&.id, connector_id: connector&.id)

      alert = Alert.transaction(requires_new: true) do
        Alert.create!(kind:, charger:, connector:, charging_session:, error_code:, opened_at: Time.current)
      end
      Alerts.changed
      alert
    rescue ActiveRecord::RecordNotUnique
      nil # Opened by someone else a moment ago.
    end
  end
end
