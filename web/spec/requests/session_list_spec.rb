require "rails_helper"

RSpec.describe "Session list", type: :request do
  let(:asha) { create(:customer, name: "Asha Rao") }
  let(:vikram) { create(:customer, name: "Vikram Shetty") }
  let(:charger) { create(:charger, identity: "KR-12") }
  let(:other_charger) { create(:charger, identity: "IN-01") }

  def session_for(customer, on: charger, **attributes)
    create(:charging_session, connector: create(:connector, charger: on, number: on.connectors.count + 1), customer: customer, **attributes)
  end

  def finished(customer, **attributes)
    session = session_for(customer, status: "completed", start_wh: 10_000, latest_wh: 22_500, end_wh: 22_500, ended_at: Time.current, **attributes)
    Billing::CreateBill.call(session)
    session
  end

  def ids(**filters) = ChargingSessions::Search.call(**filters).sessions.map(&:id)

  it "filters by state and by charger, newest first" do
    done = finished(asha)
    running = session_for(asha)
    refused = session_for(nil, status: "rejected", on: other_charger)
    flagged = finished(asha, review_reason: "missing_stop")

    expect(ids).to eq([ flagged.id, refused.id, running.id, done.id ])
    expect(ids(state: "charging")).to eq([ running.id ])
    expect(ids(state: "finished")).to eq([ flagged.id, done.id ])
    expect(ids(state: "refused")).to eq([ refused.id ])
    expect(ids(state: "review")).to eq([ flagged.id ])
    expect(ids(charger_id: other_charger.id.to_s)).to eq([ refused.id ])
  end

  it "gives a page at a time" do
    stub_const("ChargingSessions::Search::PER_PAGE", 2)
    first, second, third = Array.new(3) { session_for(asha, status: "completed") }

    page = ChargingSessions::Search.call

    expect(page.sessions.map(&:id)).to eq([ third.id, second.id ])
    expect(ids(before: page.older.to_s)).to eq([ first.id ])
    expect(ChargingSessions::Search.call(before: page.older.to_s).older).to be_nil
  end

  it "shows a viewer the list with amounts" do
    finished(asha)
    sign_in create(:user)

    get charging_sessions_path

    expect(response.body).to include("Asha Rao", "KR-12, plug 1", "12.50 kWh", "₹245")
  end

  it "says so when the filters match nothing" do
    sign_in create(:user)

    get charging_sessions_path(state: "refused")

    expect(response.body).to include("Nothing matches")
  end

  it "shows a customer only their own charges, with totals" do
    finished(asha)
    finished(asha)
    finished(vikram, id_tag_code: "OTHER")
    sign_in create(:user)

    get customer_path(asha)

    expect(response.body).to include("25.00 kWh", "₹490")
    expect(response.body).not_to include("Vikram Shetty")
  end
end
