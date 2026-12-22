module Briefings
  # Counts what happened from the start of yesterday to 08:00 today. No AI here.
  class Numbers
    WORST = 3

    def self.call(day)
      window = day.yesterday.in_time_zone.beginning_of_day...day.in_time_zone.change(hour: HOUR)
      events = ChargerEvent.where(occurred_at: window)
      faults = events.where(status: "Faulted")
      offline = events.where(kind: "offline")
      ended = ChargingSession.where(status: "completed", ended_at: window)
      bills = Bill.where(charging_session_id: ended.select(:id))

      { "faults" => faults.count, "offline_drops" => offline.count,
        "stuck_charges" => Alert.where(kind: "stuck_session", opened_at: window).count,
        "charges_finished" => ended.count, "kwh_billed" => (bills.sum(:energy_wh) / 1000.0).round(2),
        "revenue" => "₹#{Money.rupees(bills.sum(:total_paise))}",
        "worst_chargers" => worst(faults.group(:charger_id).count, offline.group(:charger_id).count) }
    end

    def self.worst(faults, offline)
      ids = (faults.keys | offline.keys).sort_by { |id| [ -(faults.fetch(id, 0) + offline.fetch(id, 0)), id ] }.first(WORST)
      names = Charger.where(id: ids).pluck(:id, :identity).to_h

      ids.map { |id| { "charger" => names[id], "faults" => faults.fetch(id, 0), "offline_drops" => offline.fetch(id, 0) } }
    end
    private_class_method :worst
  end
end
