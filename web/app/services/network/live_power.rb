module Network
  # Power flowing now, by connector ID. Only a plug that is Charging, with a reading from the
  # last 30 seconds, counts: energy moves on screen only when it really does.
  class LivePower
    FRESH = 30.seconds

    def self.call(connectors)
      charging = connectors.select { |connector| connector.status == "Charging" }.map(&:id)
      sessions = ChargingSession.where(connector_id: charging, status: "active").pluck(:id, :connector_id).to_h
      latest = MeterValue.where(charging_session_id: sessions.keys, created_at: FRESH.ago..)
        .order(:measured_at).pluck(:charging_session_id, :power_w).to_h

      latest.filter_map { |session_id, power| [ sessions[session_id], power ] if power.to_i.positive? }.to_h
    end
  end
end
