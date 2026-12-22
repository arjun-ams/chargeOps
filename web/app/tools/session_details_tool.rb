class SessionDetailsTool < BaseTool
  self.description = "Shows charging sessions: give a session number, or a charger and a date."
  input :session_id, "Session number"
  input :charger, "Charger ID such as KR-12"
  input :date, "Day the charge started, such as 2026-12-22"

  LIMIT = 50

  private

  def perform
    scope = ChargingSession.includes(:bill, connector: :charger).order(:id)
    sessions = self[:session_id] ? [ by_number(scope) ] : on_day(scope)

    { count: sessions.size, sessions: sessions.map { |session| describe(session) } }
  end

  def by_number(scope)
    scope.find_by(id: self[:session_id]) or raise Refused, "Session #{self[:session_id]} was not found."
  end

  def on_day(scope)
    raise Refused, "Give session_id, or both charger and date." unless self[:charger] && self[:date]

    plugs = Connector.where(charger_id: find_charger([]).id).select(:id)
    scope.where(connector_id: plugs, started_at: date(:date).in_time_zone.all_day).limit(LIMIT).to_a
  end

  def describe(session)
    amount = Billing::Amount.for(session)
    { session_id: session.id, charger: session.connector.charger.identity, plug: session.connector.number,
      card: session.id_tag_code, state: session.status, started_at: stamp(session.started_at), ended_at: stamp(session.ended_at),
      minutes: ((session.ended_at || Time.current) - session.started_at).to_i / 60, kwh: kwh(amount.energy_wh),
      cost: rupees(session.bill&.total_paise || amount.total_paise), billed: session.bill.present?,
      needs_check: (session.review_label if session.awaiting_review?) }
  end
end
