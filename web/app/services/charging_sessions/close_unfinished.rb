module ChargingSessions
  # A new charge on a plug means the last one's stop never arrived: close it at its
  # last reading and ask a person to check it.
  class CloseUnfinished
    def self.call(connector, before:)
      ChargingSession.where(connector_id: connector.id, status: "active", started_at: ...before).find_each do |session|
        session.update!(status: "completed", end_wh: session.latest_wh, ended_at: session.energy_increased_at,
          review_reason: "missing_stop")
        Rails.logger.warn("Session #{session.id} closed without a stop, plug #{connector.number}")
      end
    end
  end
end
