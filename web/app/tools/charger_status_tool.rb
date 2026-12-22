class ChargerStatusTool < BaseTool
  self.description = "Shows one charger now: its plugs, any running charge and open alerts."
  input :charger, "Charger ID such as KR-12", required: true

  private

  def perform
    charger = find_charger
    plugs = charger.connectors.to_a
    sessions = ChargingSession.includes(:connector).where(connector_id: plugs.map(&:id), status: "active").order(:id)
    alerts = Alert.open.includes(:charger, :connector).where(charger_id: charger.id).order(:opened_at)

    { charger: charger.identity, site: charger.site.name, status: charger.display_status,
      last_heartbeat: stamp(charger.last_seen_at),
      plugs: plugs.map { |plug| { number: plug.number, status: plug.status, error_code: plug.error_code } },
      active_sessions: sessions.map { |session|
        amount = Billing::Amount.for(session)
        { session_id: session.id, plug: session.connector.number, card: session.id_tag_code,
          started_at: stamp(session.started_at), kwh: kwh(amount.energy_wh), cost_so_far: rupees(amount.total_paise) }
      },
      open_alerts: alerts.map { |alert| { problem: alert.title, detail: alert.detail, since: stamp(alert.opened_at) } } }
  end
end
