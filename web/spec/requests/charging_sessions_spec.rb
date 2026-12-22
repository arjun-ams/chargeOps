require "rails_helper"

RSpec.describe "Live session page", type: :request do
  include ActionCable::TestHelper

  let(:charger) { create(:charger, identity: "KR-12") }
  let(:plug) { create(:connector, charger: charger, status: "Charging") }
  let(:customer) { create(:customer, name: "Asha Rao") }
  let!(:session) { create(:charging_session, connector: plug, customer: customer, start_wh: 1000, latest_wh: 5500) }

  before { Charger.where(id: charger.id).update_all(online: true) }

  def reading(energy_wh: 5500, at: Time.current)
    MeterValue.create!(charging_session: session, measured_at: at, created_at: at, energy_wh: energy_wh, power_w: 50_000)
  end

  def open_page(user = create(:user))
    sign_in user
    get charging_session_path(session)
  end

  describe "the cost" do
    it "is energy at the price copied at the start, plus the fee" do
      site_tariff = Tariff.find_by!(site_id: charger.site_id)
      site_tariff.update!(rate_paise_per_kwh: 9999)

      expect(Billing::Amount.for(session)).to have_attributes(energy_wh: 4500, energy_paise: 8100, total_paise: 10_100)
    end

    it "rounds half a paisa up, and a refused charge costs nothing" do
      session.assign_attributes(latest_wh: 1001, rate_paise_per_kwh: 1500)
      expect(Billing::Amount.for(session).energy_paise).to eq(2)

      session.status = "rejected"
      expect(Billing::Amount.for(session).total_paise).to eq(0)
    end
  end

  it "shows a viewer the figures and graph, with no Stop button" do
    reading

    open_page

    expect(response.body).to include("Asha Rao", "4.50", "₹101", "50 kW", "reactor-ring", "graph-line")
    expect(response.body).not_to include("Stop charging")
  end

  it "stops moving when the readings stop" do
    reading(at: 2.minutes.ago)

    open_page

    expect(response.body).to include("Not getting energy just now", "Last reading at", "0 kW")
    expect(response.body).not_to include("reactor-ring")
  end

  it "gives an operator a Stop button, gone once the charge is over" do
    open_page(create(:user, :operator))
    expect(response.body).to include("Stop charging")

    session.update!(status: "completed", end_wh: 5500, ended_at: Time.current)
    get charging_session_path(session)

    expect(response.body).to include("Finished", "Amount")
    expect(response.body).not_to include("Stop charging")
  end

  it "shows the bill when the charge is over" do
    session.update!(status: "completed", end_wh: 13_500, start_wh: 1000, ended_at: Time.current)
    Billing::CreateBill.call(session)

    open_page

    expect(response.body).to include("Bill", "Session fee", "₹225", "₹245")
  end

  it "is linked from the charger page" do
    sign_in create(:user)

    get charger_path(charger)

    expect(response.body).to include("Watch", charging_session_path(session))
  end

  it "is redrawn when its charger changes" do
    expect { Network::Broadcast.call(charger.id) }.to have_broadcasted_to("session_#{session.id}")
  end
end
