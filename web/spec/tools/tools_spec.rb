require "rails_helper"

RSpec.describe "AI tools" do
  include ActiveSupport::Testing::TimeHelpers

  let(:site) { create(:site, name: "Koramangala") }
  let!(:charger) { create(:charger, identity: "KR-12", site: site) }
  let!(:plug) { create(:connector, charger: charger, status: "Charging") }
  let(:customer) { create(:customer, name: "Asha Rao", email: "asha@example.com", phone: "9999999999") }
  let(:viewer) { create(:user) }
  let(:operator) { create(:user, :operator) }

  before { Charger.where(id: charger.id).update_all(online: true, last_seen_at: Time.current) }

  around { |example| travel_to(Time.zone.parse("2026-12-22 15:00")) { example.run } }

  def session(**attributes)
    create(:charging_session, connector: plug, customer: customer, id_tag_code: "RFID-123", started_at: 1.hour.ago,
      start_wh: 10_000, latest_wh: 22_500, **attributes)
  end

  def finished
    session(status: "completed", end_wh: 22_500, ended_at: 10.minutes.ago).tap { |done| Billing::CreateBill.call(done) }
  end

  def use(tool, user: viewer, **inputs) = tool.call(user: user, inputs: inputs)

  READ_TOOLS = [ ListChargersTool, ChargerStatusTool, FaultHistoryTool, SessionDetailsTool, SiteSummaryTool, ActionStatusTool ].freeze

  it "has the seven tools, and only reset is closed to viewers" do
    expect((READ_TOOLS + [ ResetChargerTool ]).map(&:tool_name)).to eq(%w[
      list_chargers charger_status fault_history session_details site_summary action_status reset_charger ])
    expect(READ_TOOLS.map(&:roles).uniq).to eq([ User::ROLES ])
    expect(ResetChargerTool.roles).to eq(%w[ admin operator ])
  end

  it "lists chargers by site and state" do
    create(:charger, identity: "IN-01")

    expect(use(ListChargersTool)[:count]).to eq(2)
    expect(use(ListChargersTool, site: "koramangala", status: "Charging")[:chargers].pluck(:charger)).to eq([ "KR-12" ])
    expect(use(ListChargersTool, status: "offline")[:chargers].pluck(:charger)).to eq([ "IN-01" ])
  end

  it "shows a charger's plugs, running charge and alerts" do
    session
    Alerts::Open.call(kind: "offline", charger: charger)

    result = use(ChargerStatusTool, charger: "kr-12")

    expect(result[:plugs]).to eq([ { number: 1, status: "Charging", error_code: nil } ])
    expect(result[:active_sessions].sole).to include(card: "RFID-123", kwh: 12.5, cost_so_far: "₹245.00")
    expect(result[:open_alerts].sole).to include(problem: "KR-12 is offline")
  end

  it "counts faults in the time range" do
    [ 1.hour.ago, 2.hours.ago, 3.days.ago ].each do |at|
      ChargerEvent.create!(charger: charger, connector: plug, kind: "status", status: "Faulted", error_code: "GroundFailure", occurred_at: at)
    end

    result = use(FaultHistoryTool, charger: "KR-12")

    expect(result).to include(fault_count: 2, counts: { "GroundFailure" => 2 })
    expect(use(FaultHistoryTool, charger: "KR-12", from: "2026-12-18T00:00")[:fault_count]).to eq(3)
  end

  it "describes a session by number or by charger and day, with no personal data" do
    done = finished

    by_number = use(SessionDetailsTool, session_id: done.id)
    by_day = use(SessionDetailsTool, charger: "KR-12", date: "2026-12-22")

    expect(by_number[:sessions].sole).to include(card: "RFID-123", kwh: 12.5, cost: "₹245.00", billed: true, minutes: 50)
    expect(by_day).to eq(by_number)
    expect([ by_number, use(ChargerStatusTool, charger: "KR-12") ].to_json).not_to match(/Asha|example\.com|9999999999/)
  end

  it "sums up a site's day" do
    finished
    Alert.create!(kind: "offline", charger: charger, opened_at: Time.zone.parse("2026-12-22 00:00"), resolved_at: Time.zone.parse("2026-12-22 01:30"))

    expect(use(SiteSummaryTool, site: "Koramangala", date: "2026-12-22")).to include(
      charges_finished: 1, kwh_billed: 12.5, revenue: "₹245.00", uptime_percent: 90.0, faults: 0)
  end

  it "totals every site in one call when no site is named" do
    finished
    other = create(:site, name: "Indiranagar")

    result = use(SiteSummaryTool, date: "2026-12-22")

    expect(result).to include(site: "All sites", charges_finished: 1, kwh_billed: 12.5, revenue: "₹245.00")
    expect(result[:sites].pluck(:site, :revenue)).to eq([ [ other.name, "₹0.00" ], [ "Koramangala", "₹245.00" ] ])
    expect(Morbis::Card.from("site_summary", result)["rows"].first).to eq([ "All sites", "1", "12.5", "₹245.00" ])
  end

  it "says what is wrong with bad input instead of failing" do
    expect(use(ChargerStatusTool, charger: "NOPE")).to eq(error: "Charger NOPE was not found.")
    expect(use(ChargerStatusTool)).to eq(error: "charger is needed.")
    expect(use(ListChargersTool, colour: "red")).to eq(error: "Unknown input: colour.")
    expect(use(ListChargersTool, status: "broken")[:error]).to start_with("status must be one of")
    expect(use(SessionDetailsTool, session_id: "0")).to eq(error: "Session 0 was not found.")
    expect(use(SessionDetailsTool, charger: "KR-12", date: "yesterday")[:error]).to include("must be a date")
    expect(use(SiteSummaryTool, site: "Koramangala", date: "2027-01-01")[:error]).to include("not started")
    expect(use(ActionStatusTool, request_id: "0")).to eq(error: "Request 0 was not found.")
  end

  it "writes every call to the audit log, refused ones too" do
    use(ChargerStatusTool, charger: "KR-12")
    use(ResetChargerTool, charger: "KR-12", type: "Soft", reason: "stuck")

    logs = AuditLog.where(action: "tool.used").order(:id)
    expect(logs.map { |log| [ log.source, log.user_id, log.details["name"] ] }).to eq([ [ "ai", viewer.id, "charger_status" ], [ "ai", viewer.id, "reset_charger" ] ])
    expect(logs.first.details["inputs"]).to eq("charger: KR-12")
    expect(logs.last.details["result"]).to include("not allowed")
    expect(PendingAction.count).to eq(0)
  end

  describe "reset_charger" do
    def ask(user: operator) = use(ResetChargerTool, user: user, charger: "KR-12", type: "soft", reason: "Stuck in Faulted")

    it "saves a request and sends nothing to the charger" do
      expect(Redis).not_to receive(:new)

      result = ask

      expect(result).to include(status: "pending", note: a_string_including("Nothing has been sent"))
      expect(PendingAction.sole).to have_attributes(payload: { "type" => "Soft" }, requested_by_id: operator.id)
      expect(Command.count).to eq(0)
    end

    it "keeps one waiting request per charger, which expires after 5 minutes" do
      first = ask[:request_id]
      expect(ask(user: create(:user, :admin))[:request_id]).to eq(first)

      travel 6.minutes

      expect(use(ActionStatusTool, request_id: first)).to include(status: "expired", charger_answer: nil)
      expect(ask[:request_id]).not_to eq(first)
    end

    it "refuses for an offline charger" do
      Charger.where(id: charger.id).update_all(online: false)

      expect(ask[:error]).to include("offline")
    end
  end

  describe "the audit page", type: :request do
    it "shows what the AI used" do
      use(ChargerStatusTool, charger: "KR-12")
      sign_in create(:user, :admin)

      get audit_logs_path

      expect(response.body).to include("AI used charger_status", "charger: KR-12")
    end
  end
end
