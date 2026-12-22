require "rails_helper"

RSpec.describe "Alerts" do
  include ActiveJob::TestHelper
  include ActiveSupport::Testing::TimeHelpers

  let(:connection) { SecureRandom.uuid }
  let!(:charger) { create(:charger, identity: "KR-12") }
  let!(:plug) { create(:connector, charger: charger, number: 1) }

  before { Charger.where(id: charger.id).update_all(online: true, connection_id: connection, last_seen_at: Time.current) }

  def message(type, action: "", payload: {}, at: Time.current)
    Ocpp::Message.from("type" => type, "charger" => "KR-12", "connection" => connection, "at" => at.utc.iso8601(3),
      "msg_id" => "m1", "action" => action, "payload" => JSON.generate(payload))
  end

  def report(status, error: "NoError")
    Ocpp::Dispatcher.call(message("call", action: "StatusNotification", payload: { connectorId: 1, status: status, errorCode: error }))
  end

  describe "a fault" do
    it "opens one alert however often it is reported, and resolves it when cleared" do
      2.times { report("Faulted", error: "GroundFailure") }
      report("Faulted", error: "OtherError")

      expect(Alert.pluck(:kind, :error_code)).to eq([ [ "fault", "GroundFailure" ] ])

      report("Available")

      expect(Alert.open).to be_empty
    end
  end

  describe "an offline charger" do
    it "waits a minute after the connection closes, then resolves when it is back" do
      Ocpp::Dispatcher.call(message("disconnected"))
      Alerts::Check.call
      expect(Alert.count).to eq(0)

      travel 61.seconds
      2.times { Alerts::Check.call }
      expect(Alert.open.pluck(:kind)).to eq([ "offline" ])

      Ocpp::Dispatcher.call(message("connected"))
      expect(Alert.open).to be_empty
    end

    it "says so at once for a charger that has already been silent" do
      Charger.where(id: charger.id).update_all(last_seen_at: 2.minutes.ago)

      Network::MarkSilentOffline.call

      expect(Alert.open.pluck(:kind)).to eq([ "offline" ])
    end

    it "ignores a charger that never connected" do
      create(:charger)

      travel 2.minutes
      Alerts::Check.call

      expect(Alert.count).to eq(0)
    end
  end

  describe "a stuck charge" do
    let!(:session) { create(:charging_session, connector: plug, started_at: 20.minutes.ago, energy_increased_at: 11.minutes.ago) }

    before { plug.update!(status: "Charging") }

    it "opens once, and resolves when energy moves again" do
      2.times { Alerts::Check.call }
      expect(Alert.open.pluck(:kind, :charging_session_id)).to eq([ [ "stuck_session", session.id ] ])

      ChargingSession.where(id: session.id).update_all(energy_increased_at: Time.current)
      Alerts::Check.call

      expect(Alert.open).to be_empty
    end

    it "leaves a car that paused itself alone" do
      plug.update!(status: "SuspendedEV")

      Alerts::Check.call

      expect(Alert.count).to eq(0)
    end
  end

  it "keeps one open app-delay alert" do
    2.times { Alerts::Open.call(kind: "consumer_behind") }

    expect(Alert.count).to eq(1)
  end

  it "has the database refuse a second open alert" do
    Alerts::Open.call(kind: "consumer_behind")

    expect { Alert.create!(kind: "consumer_behind", opened_at: Time.current) }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "sends each person their bell and lists" do
    user = create(:user)

    expect { perform_enqueued_jobs { report("Faulted") } }.to have_broadcasted_to("notifications_#{user.id}").at_least(:once)
  end
end
