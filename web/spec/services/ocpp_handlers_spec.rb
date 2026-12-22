require "rails_helper"

# Every handler with a message recorded from the simulator, each sent twice.
RSpec.describe "OCPP charge handlers" do
  let(:site) { create(:site) }
  let!(:charger) { create(:charger, identity: "KR-12", site: site) }
  let!(:plug) { create(:connector, charger: charger, number: 1) }
  let!(:card) { create(:id_tag, code: "RFID-123") }

  def recorded(name, **changes)
    _, message_id, action, payload = JSON.parse(file_fixture("#{name}.json").read)
    build_message(action, payload.merge(changes.stringify_keys), message_id)
  end

  def build_message(action, payload, message_id = "m1")
    Ocpp::Message.new(type: "call", charger: "KR-12", connection_id: SecureRandom.uuid, received_at: Time.current,
      message_id: message_id, action: action, payload: payload)
  end

  # Sends a message twice and checks that both answers match.
  def twice(message)
    first, second = 2.times.map { Ocpp::Dispatcher.call(message) }
    expect(second).to eq(first)
    first.last.deep_stringify_keys
  end

  def start(**changes) = twice(recorded("start_transaction", **changes))

  def session = ChargingSession.order(:id).last

  def meter(energy, at:, unit: "Wh", transaction: session.id)
    build_message("MeterValues", { "transactionId" => transaction, "connectorId" => 1, "meterValue" => [
      { "timestamp" => at, "sampledValue" => [ { "value" => energy, "unit" => unit } ] }
    ] })
  end

  def stop(meter_stop = 22_500, transaction: session.id)
    twice(recorded("stop_transaction", transactionId: transaction, meterStop: meter_stop))
  end

  describe "StatusNotification" do
    it "saves a plug's status and one diary row" do
      twice(recorded("status_notification"))

      expect(plug.reload).to have_attributes(status: "Charging", error_code: nil)
      expect(ChargerEvent.where(kind: "status").pluck(:connector_id, :status)).to eq([ [ plug.id, "Charging" ] ])
    end

    it "keeps the error code of a fault" do
      twice(recorded("status_notification_faulted"))

      expect(plug.reload).to have_attributes(status: "Faulted", error_code: "GroundFailure")
    end

    it "treats connector 0 as the whole charger" do
      twice(recorded("status_notification", connectorId: 0, status: "Available"))

      expect(charger.reload.status).to eq("Available")
    end

    it "ignores a plug the charger does not have" do
      expect(twice(recorded("status_notification", connectorId: 4))).to eq({})
      expect(ChargerEvent.count).to eq(0)
    end
  end

  describe "Authorize" do
    it "accepts a known card, in any letter case" do
      expect(twice(recorded("authorize", idTag: "rfid-123"))).to eq("idTagInfo" => { "status" => "Accepted" })
    end

    it "says Blocked or Invalid" do
      card.update!(status: "blocked")

      expect(twice(recorded("authorize")).dig("idTagInfo", "status")).to eq("Blocked")
      expect(twice(recorded("authorize", idTag: "NOBODY")).dig("idTagInfo", "status")).to eq("Invalid")
    end
  end

  describe "StartTransaction" do
    it "creates one session with a copy of the price" do
      reply = start

      expect(ChargingSession.count).to eq(1)
      expect(reply).to eq("transactionId" => session.id, "idTagInfo" => { "status" => "Accepted" })
      expect(session).to have_attributes(status: "active", connector_id: plug.id, customer_id: card.customer_id,
        start_wh: 10_000, latest_wh: 10_000, rate_paise_per_kwh: 1800, session_fee_paise: 2000)
    end

    it "saves a blocked card's session as rejected" do
      card.update!(status: "blocked")

      expect(start.dig("idTagInfo", "status")).to eq("Blocked")
      expect(session.status).to eq("rejected")
    end

    it "saves an unknown card's session as rejected, with no customer" do
      expect(start(idTag: "NOBODY").dig("idTagInfo", "status")).to eq("Invalid")
      expect(session).to have_attributes(status: "rejected", customer_id: nil)
    end

    it "closes a charge whose stop never arrived" do
      start
      old = session
      Ocpp::Dispatcher.call(meter("12000", at: "2026-12-21T11:43:00Z"))

      start(timestamp: "2026-12-21T12:00:00Z", meterStart: 12_500)

      expect(old.reload).to have_attributes(status: "completed", end_wh: 12_000, review_reason: "missing_stop",
        ended_at: Time.iso8601("2026-12-21T11:43:00Z"))
      expect(session).to have_attributes(status: "active", start_wh: 12_500)
    end

    it "answers Invalid for a plug the charger does not have" do
      expect(start(connectorId: 3)).to eq("transactionId" => 0, "idTagInfo" => { "status" => "Invalid" })
      expect(ChargingSession.count).to eq(0)
    end
  end

  describe "MeterValues" do
    before { start }

    it "saves a recorded reading once and moves the total up" do
      twice(recorded("meter_values", transactionId: session.id))

      expect(MeterValue.pluck(:energy_wh, :power_w)).to eq([ [ 10_160, 150_000 ] ])
      expect(session.latest_wh).to eq(10_160)
    end

    it "turns kWh into Wh and never lowers the total" do
      twice(meter("11.5", unit: "kWh", at: "2026-12-21T11:43:00Z"))
      twice(meter("11000", at: "2026-12-21T11:43:10Z"))

      expect(session).to have_attributes(latest_wh: 11_500, energy_increased_at: Time.iso8601("2026-12-21T11:43:00Z"))
      expect(MeterValue.count).to eq(2)
    end

    it "ignores readings for another charger's session" do
      other = create(:charging_session)

      twice(meter("99999", at: "2026-12-21T11:43:00Z", transaction: other.id))

      expect(MeterValue.count).to eq(0)
      expect(other.reload.latest_wh).to eq(1000)
    end
  end

  describe "StopTransaction" do
    before { start }

    it "closes the session, and a second stop changes nothing" do
      expect(stop).to eq({})
      stop(30_000)

      expect(session).to have_attributes(status: "completed", end_wh: 22_500, latest_wh: 22_500,
        stop_reason: "Local", review_reason: nil)
    end

    it "marks a meter that went backwards for review" do
      stop(9_000)

      expect(session).to have_attributes(status: "completed", end_wh: 9_000, review_reason: "meter_went_backwards")
    end

    it "keeps a rejected session rejected" do
      card.update!(status: "blocked")
      start(timestamp: "2026-12-21T12:00:00Z")
      stop(10_000)

      expect(session).to have_attributes(status: "rejected", end_wh: 10_000)
    end

    it "replaces the estimate when a missing stop arrives late, keeping the review mark" do
      old = session
      start(timestamp: "2026-12-21T12:00:00Z")

      stop(14_000, transaction: old.id)

      expect(old.reload).to have_attributes(status: "completed", end_wh: 14_000, stop_reason: "Local", review_reason: "missing_stop")
      expect(Bill.where(charging_session_id: old.id).sole.energy_wh).to eq(14_000 - old.start_wh)
    end

    it "puts a checked session back on the list when a late stop changes its figures" do
      old = session
      start(timestamp: "2026-12-21T12:00:00Z")
      ChargingSessions::MarkReviewed.call(old.reload, by: create(:user, :operator))

      stop(14_000, transaction: old.id)

      expect(old.reload).to have_attributes(reviewed_at: nil, reviewed_by_id: nil)
    end

    it "bills the ₹245 example once, at the price copied at the start" do
      Tariff.find_by!(site_id: site.id).update!(rate_paise_per_kwh: 9999)

      stop(22_500)

      expect(Bill.where(charging_session_id: session.id).sole).to have_attributes(
        energy_wh: 12_500, rate_paise_per_kwh: 1800, energy_paise: 22_500, fee_paise: 2000, total_paise: 24_500)
    end

    it "makes no bill when the meter went backwards" do
      stop(9_000)

      expect(Bill.count).to eq(0)
    end

    it "accepts a stop for an unknown session" do
      expect(stop(1, transaction: 0)).to eq({})
    end
  end
end
