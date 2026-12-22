require "rails_helper"

RSpec.describe "Live network screens" do
  include ActionCable::TestHelper

  let(:site) { create(:site) }
  let!(:charger) { create(:charger, identity: "KR-12", site: site) }
  let!(:plug) { create(:connector, charger: charger, number: 1, status: "Charging") }

  before { Charger.where(id: charger.id).update_all(online: true, status: "Available", connection_id: SecureRandom.uuid) }

  def charging_session(power_w:, read: Time.current)
    session = create(:charging_session, connector: plug, latest_wh: 3500, start_wh: 1000)
    MeterValue.create!(charging_session: session, measured_at: read, created_at: read, energy_wh: 3500, power_w: power_w)
  end

  def home = ApplicationController.render(HomeNetworkComponent.new(Network::Snapshot.load), layout: false)

  def page = ApplicationController.render(ChargerLiveComponent.new(Network::ChargerDetails.load(charger.id)), layout: false)

  it "shows power flowing only with a fresh reading above zero" do
    charging_session(power_w: 50_000)

    expect(home).to include("50 kW", 'class="flow"', "map-link on", "2.5 kWh")
    expect(page).to include("50 kW", "2.50 kWh", 'class="flow')
  end

  it "shows no flow once readings stop" do
    charging_session(power_w: 50_000, read: 2.minutes.ago)

    expect(home).to include("Charging", "0 kW")
    expect(home).not_to include('class="flow"', "map-link on")
  end

  it "lets one faulted plug decide what the charger shows" do
    create(:connector, charger: charger, number: 2, status: "Faulted")

    expect(home).to include("Fault", "Open KR-12", "tile-fault")
  end

  it "shows an offline charger as offline, with no flow" do
    charging_session(power_w: 50_000)
    Charger.where(id: charger.id).update_all(online: false)

    expect(home).to include("1 charger offline", "0 of 1", "0 cars")
    expect(home).not_to include('class="flow"')
  end

  describe "sending changes" do
    let(:redis) { Redis.new(url: Rails.configuration.x.redis_url) }
    let(:consumer) { Ocpp::Consumer.new(redis: redis, block_ms: nil, retry_delay: 0) }

    before do
      redis.flushdb
      consumer.step
    end

    def send_call(action, payload)
      redis.xadd("ocpp:inbound", { "type" => "call", "charger" => "KR-12", "connection" => Charger.find(charger.id).connection_id,
        "at" => Time.current.utc.iso8601(3), "msg_id" => "m1", "action" => action, "payload" => JSON.generate(payload) })
      consumer.step
    end

    it "redraws Home and the charger page when a status changes" do
      expect { send_call("StatusNotification", { connectorId: 1, status: "Finishing", errorCode: "NoError" }) }
        .to have_broadcasted_to("network").and have_broadcasted_to("charger_#{charger.id}")
    end

    it "sends nothing for a heartbeat that changes nothing" do
      expect { send_call("Heartbeat", {}) }.not_to have_broadcasted_to("network")
    end

    it "redraws when a heartbeat brings a charger back online" do
      Charger.where(id: charger.id).update_all(online: false)

      expect { send_call("Heartbeat", {}) }.to have_broadcasted_to("network")
    end

    it "still finishes the message if drawing fails" do
      allow(Network::Snapshot).to receive(:load).and_raise("boom")

      send_call("StatusNotification", { connectorId: 1, status: "Available", errorCode: "NoError" })

      expect(redis.xpending("ocpp:inbound", "rails")["size"]).to eq(0)
      expect(FailedMessage.count).to eq(0)
    end
  end
end
