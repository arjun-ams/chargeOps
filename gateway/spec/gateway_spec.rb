require "gateway"
require "async/http/endpoint"
require "async/websocket/client"
require "falcon/server"
require "socket"

RSpec.describe Gateway do
  url = ENV.fetch("REDIS_TEST_URL", "redis://localhost:6379/14")
  key = "0123456789abcdef0123456789abcdef01234567"
  raw_key = [ key ].pack("H*")

  let(:redis) { Redis.new(url: url) }
  let(:app) { Gateway::App.new(bus: Gateway::Bus.new(url), reply_timeout: 0.5, poll_interval: 0.01) }

  before do
    redis.flushdb
    redis.hset("ocpp:chargers", "KR-12", BCrypt::Password.create(key, cost: BCrypt::Engine::MIN_COST))
    allow(Gateway).to receive(:log)
  end

  # Runs the gateway on a spare port for the length of one example.
  def serving(app)
    port = TCPServer.open("127.0.0.1", 0) { |server| server.addr[1] }
    Sync do |task|
      endpoint = Async::HTTP::Endpoint.parse("http://127.0.0.1:#{port}")
      server = Falcon::Server.new(Falcon::Server.rack_middleware(app, cache: false), endpoint)
      running = server.run
      task.sleep(0.05)
      yield port, task
    ensure
      running&.stop
    end
  end

  def connect(port, charger: "KR-12", user: charger, password:, protocols: [ "ocpp1.6" ])
    endpoint = Async::HTTP::Endpoint.parse("http://127.0.0.1:#{port}/ocpp/#{charger}")
    headers = [ [ "authorization", "Basic #{[ "#{user}:#{password}" ].pack('m0')}" ] ]
    Async::WebSocket::Client.connect(endpoint, headers: headers, protocols: protocols)
  end

  def status_of
    yield
    nil
  rescue Async::WebSocket::ConnectionError => error
    error.response.status
  end

  def exchange(socket, frame)
    socket.send_text(frame.is_a?(String) ? frame : JSON.generate(frame))
    socket.flush
    JSON.parse(socket.read.buffer)
  end

  def inbound = redis.xrange("ocpp:inbound").map(&:last)

  def eventually(task)
    100.times do
      return if yield

      task.sleep(0.01)
    end
    raise "did not happen"
  end

  describe "login" do
    it "accepts the raw key bytes a charger sends, and the 40-character text" do
      serving(app) do |port|
        [ raw_key, key ].each { |password| connect(port, password: password).close }
      end

      expect(inbound.count { |entry| entry["type"] == "connected" }).to eq(2)
    end

    it "refuses a wrong password, an unknown charger and a mismatched username" do
      serving(app) do |port|
        expect(status_of { connect(port, password: "wrong") }).to eq(401)
        expect(status_of { connect(port, charger: "KR-99", password: raw_key) }).to eq(401)
        expect(status_of { connect(port, user: "KR-13", password: raw_key) }).to eq(401)
        expect(status_of { connect(port, password: raw_key, protocols: [ "ocpp2.0" ]) }).to eq(400)
      end

      expect(inbound).to be_empty
    end

    it "refuses with 503 when Redis cannot be reached" do
      broken = Gateway::App.new(bus: Gateway::Bus.new("redis://127.0.0.1:1/0"))

      serving(broken) { |port| expect(status_of { connect(port, password: raw_key) }).to eq(503) }
    end
  end

  describe "messages" do
    it "stores a call and sends back the reply Rails leaves" do
      serving(app) do |port, task|
        socket = connect(port, password: raw_key)
        rails = task.async do
          eventually(task) { inbound.any? { |entry| entry["type"] == "call" } }
          call = inbound.find { |entry| entry["type"] == "call" }
          redis.set("ocpp:reply:KR-12:#{call['connection']}:m1", JSON.generate([ 3, "m1", { status: "Accepted" } ]))
        end

        expect(exchange(socket, [ 2, "m1", "BootNotification", { chargePointModel: "X" } ])).to eq([ 3, "m1", { "status" => "Accepted" } ])
        rails.wait
        socket.close
      end

      call = inbound.find { |entry| entry["type"] == "call" }
      expect(call).to include("charger" => "KR-12", "msg_id" => "m1", "action" => "BootNotification")
      expect(JSON.parse(call["payload"])).to eq("chargePointModel" => "X")
      expect(Time.iso8601(call["at"])).to be_within(5).of(Time.now)
    end

    it "answers InternalError when no reply comes in time" do
      serving(app) do |port|
        socket = connect(port, password: raw_key)

        expect(exchange(socket, [ 2, "m2", "Heartbeat", {} ]).first(3)).to eq([ 4, "m2", "InternalError" ])
        socket.close
      end
    end

    it "answers InternalError at once when Redis stops mid-connection" do
      bus = Gateway::Bus.new(url)
      serving(Gateway::App.new(bus: bus, reply_timeout: 5)) do |port|
        socket = connect(port, password: raw_key)
        allow(bus).to receive(:add).and_raise(Gateway::Bus::Unavailable, "down")

        started = Time.now
        expect(exchange(socket, [ 2, "m3", "Heartbeat", {} ]).first(3)).to eq([ 4, "m3", "InternalError" ])
        expect(Time.now - started).to be < 1
        socket.close
      end
    end

    it "rejects a broken call and ignores junk without dropping the connection" do
      serving(app) do |port|
        socket = connect(port, password: raw_key)
        socket.send_text("not json")

        expect(exchange(socket, [ 2, "m4", "Heartbeat" ]).first(3)).to eq([ 4, "m4", "FormationViolation" ])
        socket.close
      end

      expect(inbound.map { |entry| entry["type"] }).not_to include("call")
    end

    it "puts a charger's answer to a command in ocpp:results" do
      serving(app) do |port, task|
        socket = connect(port, password: raw_key)
        socket.send_text(JSON.generate([ 3, "c1", { status: "Accepted" } ]))
        socket.flush
        eventually(task) { redis.xlen("ocpp:results") == 1 }
        socket.close
      end

      expect(redis.xrange("ocpp:results").first.last).to include("type" => "result", "msg_id" => "c1")
    end
  end

  describe "commands" do
    def command(charger: "KR-12", id: "c9", expires_at: Time.now + 30)
      redis.xadd("ocpp:commands", { "charger" => charger, "msg_id" => id, "action" => "Reset",
        "payload" => JSON.generate(type: "Soft"), "expires_at" => expires_at.utc.iso8601(3) })
    end

    it "sends a command to the connected charger, dropping expired ones and other chargers'" do
      command(id: "old")

      serving(app) do |port, task|
        socket = connect(port, password: raw_key)
        eventually(task) { app.connections["KR-12"] }
        command(id: "late", expires_at: Time.now - 1)
        command(id: "elsewhere", charger: "KR-13")
        command

        expect(JSON.parse(socket.read.buffer)).to eq([ 2, "c9", "Reset", { "type" => "Soft" } ])
        socket.close
      end
    end
  end

  describe "connections" do
    it "closes the older connection and reports each disconnect with its own ID" do
      serving(app) do |port, task|
        first = connect(port, password: raw_key)
        eventually(task) { app.connections["KR-12"] }
        older = app.connections["KR-12"].id
        second = connect(port, password: raw_key)
        eventually(task) { inbound.any? { |entry| entry["type"] == "disconnected" } }

        expect(app.connections["KR-12"].id).not_to eq(older)
        expect(inbound.find { |entry| entry["type"] == "disconnected" }["connection"]).to eq(older)
        first.close
        second.close
      end
    end
  end
end
