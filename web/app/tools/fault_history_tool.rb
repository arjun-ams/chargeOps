class FaultHistoryTool < BaseTool
  self.description = "Lists a charger's faults and disconnections in a time range, with counts per fault code."
  input :charger, "Charger ID such as KR-12", required: true
  input :from, "Start time, Indian time. Default: 24 hours ago"
  input :to, "End time, Indian time. Default: now"

  LIMIT = 100

  private

  def perform
    charger = find_charger([])
    to = time(:to, Time.current)
    from = time(:from, to - 24.hours)
    raise Refused, "from must be before to." unless from < to

    events = ChargerEvent.includes(:connector).where(charger_id: charger.id, occurred_at: from..to)
    faults = events.where(status: "Faulted")
    offline = events.where(kind: "offline")

    { charger: charger.identity, from: stamp(from), to: stamp(to),
      fault_count: faults.count, counts: faults.group(:error_code).count.transform_keys { |code| code || "Unknown" },
      faults: faults.order(occurred_at: :desc).limit(LIMIT).map { |event|
        { at: stamp(event.occurred_at), plug: event.connector&.number, error_code: event.error_code, vendor_code: event.vendor_error_code }
      },
      offline_count: offline.count, went_offline: offline.order(occurred_at: :desc).limit(LIMIT).map { |event| stamp(event.occurred_at) } }
  end
end
