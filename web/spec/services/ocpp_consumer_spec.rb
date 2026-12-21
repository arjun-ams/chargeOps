require "rails_helper"

RSpec.describe Ocpp::Consumer do
  let(:redis) { Redis.new(url: Rails.configuration.x.redis_url) }
  let(:consumer) { described_class.new(redis: redis, block_ms: nil, retry_delay: 0) }
  let(:connection_id) { SecureRandom.uuid }
  let!(:charger) { create(:charger, identity: "KR-12") }

  before do
    redis.flushdb
    consumer.step # creates the group
  end

  def add(type, charger_identity: "KR-12", connection: connection_id, at: Time.current, message_id: "", action: "", payload: "")
    redis.xadd("ocpp:inbound", {
      "type" => type, "charger" => charger_identity, "connection" => connection, "at" => at.utc.iso8601(3),
      "msg_id" => message_id, "action" => action, "payload" => payload
    })
  end

  # A message recorded from the simulator.
  def add_recorded(name)
    _, message_id, action, payload = JSON.parse(file_fixture("#{name}.json").read)
    add("call", message_id: message_id, action: action, payload: JSON.generate(payload))
    message_id
  end

  def work
    nil while consumer.step
  end

  def reply_to(message_id, connection: connection_id)
    reply = redis.get("ocpp:reply:KR-12:#{connection}:#{message_id}")
    reply && JSON.parse(reply)
  end

  def unfinished = redis.xpending("ocpp:inbound", "rails")["size"]

  describe "recorded messages, each sent twice" do
    it "accepts a boot and saves the model and firmware" do
      add("connected")
      message_id = 2.times.map { add_recorded("boot_notification") }.first
      work

      expect(reply_to(message_id)).to match([ 3, message_id, include("status" => "Accepted", "interval" => 20) ])
      expect(charger.reload).to have_attributes(vendor: "CLI-Vendor", model: "CLI-Model", serial_number: "CLI-001", firmware_version: "1.0.0")
      expect(redis.ttl("ocpp:reply:KR-12:#{connection_id}:#{message_id}")).to be_between(1, 60)
      expect(unfinished).to eq(0)
    end

    it "answers a heartbeat with the time" do
      message_id = 2.times.map { add_recorded("heartbeat") }.first
      work

      expect(reply_to(message_id)).to match([ 3, message_id, include("currentTime") ])
    end

    it "answers a security event with nothing to add" do
      message_id = 2.times.map { add_recorded("security_event_notification") }.first
      work

      expect(reply_to(message_id)).to eq([ 3, message_id, {} ])
    end
  end

  it "says NotImplemented for a message it does not handle yet" do
    add("call", message_id: "m1", action: "StartTransaction", payload: "{}")
    work

    expect(reply_to("m1").first(3)).to eq([ 4, "m1", "NotImplemented" ])
  end

  describe "online and offline" do
    it "follows connect and disconnect, and only for the current connection" do
      older = SecureRandom.uuid
      add("connected", connection: older)
      2.times { add("connected") }
      add("disconnected", connection: older)
      work

      expect(charger.reload).to have_attributes(online: true, connection_id: connection_id)

      2.times { add("disconnected") }
      work

      expect(charger.reload.online).to be(false)
    end

    it "records when the gateway got the message, and never goes back" do
      add("connected", at: 1.minute.ago)
      add("connected", at: 1.hour.ago)
      work

      expect(charger.reload.last_seen_at).to be_within(2.seconds).of(1.minute.ago)
    end
  end

  describe "the charger diary" do
    def diary = ChargerEvent.where(charger_id: charger.id).order(:occurred_at, :id).pluck(:kind)

    it "adds one row for each real change, even when messages repeat" do
      2.times { add("connected") }
      work
      2.times { add("disconnected") }
      work

      expect(diary).to eq(%w[ online offline ])
    end

    it "records a boot once, at the time the gateway got it" do
      at = 1.minute.ago
      add("connected", at: at - 1)
      _, message_id, action, payload = JSON.parse(file_fixture("boot_notification.json").read)
      2.times { add("call", at: at, message_id: message_id, action: action, payload: JSON.generate(payload)) }
      work

      expect(diary).to eq(%w[ online boot ])
      expect(ChargerEvent.order(:id).last.occurred_at).to be_within(0.01.seconds).of(at)
    end

    it "says online again when a silent charger is heard from" do
      add("connected")
      work
      Charger.where(id: charger.id).update_all(online: false)
      add_recorded("heartbeat")
      work

      expect(diary).to eq(%w[ online online ])
    end
  end

  describe "when something goes wrong" do
    it "reads an unfinished message again after a crash, with one result" do
      add_recorded("boot_notification")
      redis.xreadgroup("rails", "rails", "ocpp:inbound", ">", count: 1)
      expect(unfinished).to eq(1)

      work

      expect(unfinished).to eq(0)
      expect(charger.reload.vendor).to eq("CLI-Vendor")
    end

    it "sets a message aside after 3 tries and carries on" do
      add("call", message_id: "bad", action: "BootNotification", payload: "{}")
      heartbeat = add_recorded("heartbeat")
      work

      expect(FailedMessage.sole).to have_attributes(charger_identity: "KR-12", action: "BootNotification")
      expect(reply_to("bad").first(3)).to eq([ 4, "bad", "InternalError" ])
      expect(reply_to(heartbeat)).to be_present
      expect(unfinished).to eq(0)
    end

    it "does not count a database outage as a try" do
      add_recorded("heartbeat")
      allow(Ocpp::Dispatcher).to receive(:call).and_raise(ActiveRecord::ConnectionNotEstablished)

      4.times { expect { consumer.step }.to raise_error(ActiveRecord::ConnectionNotEstablished) }

      expect(FailedMessage.count).to eq(0)
      expect(unfinished).to eq(1)
    end

    it "marks a message from an unknown charger as done" do
      add("connected", charger_identity: "KR-99")
      work

      expect(unfinished).to eq(0)
      expect(FailedMessage.count).to eq(0)
    end

    it "starts again if Redis was emptied" do
      redis.flushdb
      consumer.step
      add("connected")
      work

      expect(charger.reload.online).to be(true)
    end
  end

  it "makes a second consumer wait for the lock" do
    first = Ocpp::ConsumerLock.new
    second = Ocpp::ConsumerLock.new

    expect(first.acquire).to be(true)
    expect(first.acquire).to be(true)
    expect(second.acquire).to be(false)

    first.release

    expect(second.acquire).to be(true)
    second.release
  end
end
