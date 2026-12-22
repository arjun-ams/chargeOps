module ChargingSessions
  # A lost stop on a plug nobody else uses would leave a session open for ever. A plug that
  # has been Available for a while, with no more energy, has no car on it.
  class CloseAbandoned
    QUIET = 10.minutes

    def self.call
      cutoff = QUIET.ago
      ChargingSession.joins(:connector)
        .where(status: "active", energy_increased_at: ..cutoff)
        .where(connectors: { status: "Available", status_changed_at: ..cutoff })
        .where("charging_sessions.started_at < connectors.status_changed_at")
        .find_each { |session| CloseUnfinished.close(session) }
    end
  end
end
