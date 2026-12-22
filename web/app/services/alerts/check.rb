module Alerts
  # The problems only time can show. Run every minute.
  class Check
    OFFLINE_FOR = 60.seconds
    STUCK_FOR = 10.minutes

    def self.call
      offline
      stuck
    end

    # A short drop is not worth a message. Chargers that never connected have no "offline" line.
    def self.offline
      down = Charger.where(online: false).to_a
      since = ChargerEvent.where(kind: "offline", charger_id: down.map(&:id)).group(:charger_id).maximum(:occurred_at)

      down.each do |charger|
        Open.call(kind: "offline", charger: charger) if since[charger.id]&.<=(OFFLINE_FOR.ago)
      end
    end

    # A plug that says Charging with no more energy. A car that paused itself is SuspendedEV,
    # and a silent charger already has its own alert.
    def self.stuck
      still = ChargingSession.joins(:connector)
        .where(status: "active", energy_increased_at: ..STUCK_FOR.ago, connectors: { status: "Charging" })

      still.joins(connector: :charger).where(chargers: { online: true }).includes(connector: :charger).each do |session|
        Open.call(kind: "stuck_session", charger: session.connector.charger, connector: session.connector, charging_session: session)
      end
      Resolve.call(Alert.where(kind: "stuck_session").where.not(charging_session_id: still.select(:id)))
    end
    private_class_method :offline, :stuck
  end
end
