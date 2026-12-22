require "rails_helper"

RSpec.describe "Remote commands", type: :request do
  include ActiveJob::TestHelper
  include ActiveSupport::Testing::TimeHelpers

  let(:redis) { Redis.new(url: Rails.configuration.x.redis_url) }
  let(:consumer) { Ocpp::Consumer.new(redis: redis, block_ms: nil, retry_delay: 0) }
  let!(:charger) { create(:charger, identity: "KR-12") }
  let!(:plug) { create(:connector, charger: charger, number: 1, status: "Available") }
  let(:operator) { create(:user, :operator) }

  before do
    redis.flushdb
    consumer.step # creates the groups
    Charger.where(id: charger.id).update_all(online: true, connection_id: SecureRandom.uuid)
  end

  def send_command(kind, **params)
    post charger_commands_path(charger), params: { kind: kind, connector_id: plug.id, **params }
  end

  def queued = redis.xrange("ocpp:commands").map(&:last)

  def answer(command, type: "result", payload: { status: "Accepted" })
    redis.xadd("ocpp:results", { "type" => type, "charger" => "KR-12", "connection" => "c", "at" => Time.current.utc.iso8601(3),
      "msg_id" => command.message_id, "action" => "", "payload" => JSON.generate(payload) })
    nil while consumer.step
  end

  describe "sending" do
    before { sign_in operator }

    it "saves it as Sending, queues it for the gateway and records who asked" do
      expect { send_command("reset", reset_type: "Hard") }.to have_enqueued_job(ExpireCommandsJob)

      command = Command.sole
      expect(command).to have_attributes(status: "sending", kind: "reset", requested_by_id: operator.id)
      expect(queued.sole).to include("charger" => "KR-12", "action" => "Reset", "msg_id" => command.message_id, "payload" => '{"type":"Hard"}')
      expect(Time.iso8601(queued.sole["expires_at"])).to be_within(2.seconds).of(30.seconds.from_now)
      expect(AuditLog.where(action: "command.sent", user_id: operator.id).count).to eq(1)
    end

    it "builds a remote start from a customer's card" do
      tag = create(:id_tag, code: "RFID-9")

      send_command("remote_start", id_tag_id: tag.id)

      expect(JSON.parse(queued.sole["payload"])).to eq("connectorId" => 1, "idTag" => "RFID-9")
    end

    it "builds a remote stop from the running session, and unlocks a plug" do
      session = create(:charging_session, connector: plug)

      send_command("remote_stop")
      send_command("unlock_connector")

      expect(queued.map { |entry| JSON.parse(entry["payload"]) }).to eq([ { "transactionId" => session.id }, { "connectorId" => 1 } ])
    end

    it "sends a double click once" do
      2.times { send_command("unlock_connector") }

      expect(queued.size).to eq(1)
    end

    it "sends nothing to an offline charger, or for something that cannot be done" do
      send_command("remote_stop")
      send_command("remote_start", id_tag_id: create(:id_tag, status: "blocked").id)
      Charger.where(id: charger.id).update_all(online: false)
      send_command("reset")

      expect(Command.count).to eq(0)
      expect(queued).to be_empty
      expect(flash[:alert]).to include("offline")
    end
  end

  describe "answers" do
    before do
      sign_in operator
      send_command("unlock_connector")
    end

    let(:command) { Command.sole }

    it "saves Unlocked as accepted, once however often it arrives" do
      2.times { answer(command, payload: { status: "Unlocked" }) }

      expect(command.reload).to have_attributes(status: "accepted", charger_answer: "Unlocked")
    end

    it "keeps the charger's own word for a refusal or an error" do
      answer(command, payload: { status: "NotSupported" })
      expect(command.reload).to have_attributes(status: "rejected", charger_answer: "NotSupported")

      get charger_path(charger)
      expect(response.body).to include("Rejected (NotSupported)")
    end

    it "treats an OCPP error as rejected" do
      answer(command, type: "error", payload: [ "NotImplemented", "no", {} ])

      expect(command.reload).to have_attributes(status: "rejected", charger_answer: "NotImplemented")
    end

    it "times out after 30 seconds, and a late answer replaces that" do
      travel 31.seconds
      ExpireCommandsJob.perform_now
      expect(command.reload.status).to eq("timed_out")

      answer(command)

      expect(command.reload.status).to eq("accepted")
    end
  end

  it "gives a viewer no buttons and refuses them" do
    sign_in create(:user)
    get charger_path(charger)
    expect(response.body).not_to include("Restart charger", "Unlock plug")

    send_command("reset")

    expect(Command.count).to eq(0)
  end

  it "shows an operator the buttons and the latest commands" do
    create(:id_tag)
    sign_in operator
    send_command("unlock_connector")

    get charger_path(charger)

    expect(response.body).to include("Start charging", "Unlock plug", "Restart charger", "Sending", operator.name)
    expect(response.body).to include(%(id="dialog-reset"), %(id="dialog-start-#{plug.id}"))
  end
end
