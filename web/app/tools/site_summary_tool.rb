class SiteSummaryTool < BaseTool
  self.description = "Sums up one day: charges, energy, revenue, uptime and faults. For one site, or for all sites " \
    "with a line for each, so never call it once per site."
  input :site, "Site name. Leave it out for all sites together."
  input :date, "Day such as 2026-12-22", required: true

  private

  def perform
    day = date(:date).in_time_zone.all_day
    raise Refused, "That day has not started yet." if day.begin > Time.current

    return summary(find_site, day) if self[:site]

    sites = Site.order(:name).to_a
    total = figures(Charger.ids, day)
    { site: "All sites", date: self[:date], **total,
      sites: sites.map { |site| summary(site, day).except(:date, :chargers) } }
  end

  def summary(site, day)
    { site: site.name, date: self[:date], **figures(Charger.where(site_id: site.id).ids, day) }
  end

  def figures(chargers, day)
    plugs = Connector.where(charger_id: chargers).select(:id)
    ended = ChargingSession.where(connector_id: plugs, status: "completed", ended_at: day)
    bills = Bill.where(charging_session_id: ended.select(:id))

    { chargers: chargers.size, charges_finished: ended.count,
      kwh_billed: kwh(bills.sum(:energy_wh)), revenue: rupees(bills.sum(:total_paise)),
      uptime_percent: uptime(chargers, day),
      faults: ChargerEvent.where(charger_id: chargers, status: "Faulted", occurred_at: day).count }
  end

  # The share of the day so far without an open offline alert.
  def uptime(chargers, day)
    return if chargers.empty?

    finish = [ day.end, Time.current ].min
    alerts = Alert.where(kind: "offline", charger_id: chargers, opened_at: ..finish)
      .where("resolved_at IS NULL OR resolved_at > ?", day.begin)
    down = alerts.sum { |alert| [ (alert.resolved_at || finish), finish ].min - [ alert.opened_at, day.begin ].max }

    (100 * (1 - down / ((finish - day.begin) * chargers.size))).clamp(0, 100).round(1)
  end
end
