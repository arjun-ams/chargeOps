module Alerts
  # The question "Explain this" puts to Morbis, written from the alert itself.
  # Load charger and connector first.
  class Question
    def self.for(alert)
      facts = [
        ("plug #{alert.connector.number}" if alert.connector),
        ("error #{alert.error_code.truncate(60)}" if alert.error_code),
        ("session #{alert.charging_session_id}" if alert.charging_session_id)
      ].compact
      about = facts.any? ? " (#{facts.join(', ')})" : ""
      ended = " It was resolved #{I18n.l(alert.resolved_at, format: '%-d %b %Y, %H:%M')}." if alert.resolved_at

      "Explain the alert: #{alert.title}#{about}, opened #{I18n.l(alert.opened_at, format: '%-d %b %Y, %H:%M')}.#{ended}"
    end
  end
end
