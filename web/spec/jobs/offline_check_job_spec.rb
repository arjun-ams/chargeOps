require "rails_helper"

RSpec.describe OfflineCheckJob do
  let(:redis) { Redis.new(url: Rails.configuration.x.redis_url) }

  before { redis.flushdb }

  def online_charger(seen:)
    create(:charger).tap { |charger| Charger.where(id: charger.id).update_all(online: true, last_seen_at: seen.ago) }
  end

  def online?(charger) = Charger.find(charger.id).online
  def offline_rows = ChargerEvent.where(kind: "offline").count

  describe "silent chargers" do
    it "marks one silent for over 40 seconds offline, once" do
      silent = online_charger(seen: 41.seconds)
      talking = online_charger(seen: 30.seconds)

      2.times { described_class.perform_now }

      expect(online?(silent)).to be(false)
      expect(online?(talking)).to be(true)
      expect(offline_rows).to eq(1)
    end

    it "blames nobody while unread messages are waiting" do
      charger = online_charger(seen: 5.minutes)
      redis.xadd("ocpp:inbound", { "type" => "call" }, id: "#{(1.minute.ago.to_f * 1000).to_i}-0")

      described_class.perform_now

      expect(online?(charger)).to be(true)
    end

    it "blames nobody while a message is stuck half done" do
      charger = online_charger(seen: 5.minutes)
      redis.xadd("ocpp:inbound", { "type" => "call" }, id: "#{(1.minute.ago.to_f * 1000).to_i}-0")
      redis.xgroup(:create, "ocpp:inbound", "rails", "0")
      redis.xreadgroup("rails", "rails", "ocpp:inbound", ">")

      described_class.perform_now

      expect(online?(charger)).to be(true)
    end

    it "checks as usual once everything is done" do
      charger = online_charger(seen: 5.minutes)
      id = redis.xadd("ocpp:inbound", { "type" => "call" }, id: "#{(1.minute.ago.to_f * 1000).to_i}-0")
      redis.xgroup(:create, "ocpp:inbound", "rails", "0")
      redis.xreadgroup("rails", "rails", "ocpp:inbound", ">")
      redis.xack("ocpp:inbound", "rails", id)

      described_class.perform_now

      expect(online?(charger)).to be(false)
    end

    it "blames nobody when Redis cannot be reached" do
      charger = online_charger(seen: 5.minutes)
      allow(Rails.configuration.x).to receive(:redis_url).and_return("redis://127.0.0.1:1/0")

      described_class.perform_now

      expect(online?(charger)).to be(true)
    end
  end

  describe "abandoned sessions" do
    def session_on_plug(status:, since:, energy: 20.minutes)
      plug = create(:connector, status: status, status_changed_at: since.ago)
      create(:charging_session, connector: plug, started_at: 30.minutes.ago, energy_increased_at: energy.ago, latest_wh: 5000)
    end

    it "closes one whose plug has been Available for 10 minutes" do
      session = session_on_plug(status: "Available", since: 11.minutes)

      2.times { described_class.perform_now }

      expect(ChargingSession.find(session.id)).to have_attributes(status: "completed", end_wh: 5000, review_reason: "missing_stop")
    end

    it "leaves alone a plug in use, just freed, or still taking energy" do
      sessions = [
        session_on_plug(status: "Charging", since: 11.minutes),
        session_on_plug(status: "Available", since: 5.minutes),
        session_on_plug(status: "Available", since: 11.minutes, energy: 2.minutes)
      ]

      described_class.perform_now

      expect(ChargingSession.where(id: sessions.map(&:id)).pluck(:status)).to all(eq("active"))
    end
  end

  it "deletes only readings older than 90 days" do
    session = create(:charging_session)
    [ 91, 89 ].each { |days| MeterValue.create!(charging_session: session, measured_at: days.days.ago, energy_wh: days) }

    DeleteOldReadingsJob.perform_now

    expect(MeterValue.pluck(:energy_wh)).to eq([ 89 ])
  end
end
