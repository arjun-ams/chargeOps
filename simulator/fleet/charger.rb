require "async/http/endpoint"
require "async/websocket/client"
require "json"
require "openssl"
require "securerandom"
require "time"

# One pretend OCPP 1.6J charger. It sends a message and waits for its answer before the next.
class FleetCharger
  CARDS = (123..132).map { |number| "RFID-#{number}" }
  READING_SECONDS = 10

  class Refused < StandardError; end

  def initialize(identity, plugs:, max_power_w:, secret:, url: "http://gateway:9000/ocpp/")
    @identity = identity
    @plugs = plugs
    @max_power_w = max_power_w
    @password = OpenSSL::HMAC.hexdigest("SHA256", secret, identity)[0, 40]
    @url = url + identity
    @meter = rand(1_000..50_000)
  end

  def connect
    headers = [ [ "authorization", "Basic #{[ "#{@identity}:#{@password}" ].pack('m0')}" ] ]
    Async::WebSocket::Client.connect(Async::HTTP::Endpoint.parse(@url), headers: headers, protocols: [ "ocpp1.6" ]) do |socket|
      @socket = socket
      yield self
    end
  end

  def boot
    answer = call("BootNotification", chargePointVendor: "Fleet", chargePointModel: "Pretend #{@max_power_w / 1000}",
      chargePointSerialNumber: "F-#{@identity}", firmwareVersion: "1.0")
    @heartbeat = answer.fetch("interval")
    1.upto(@plugs) { |plug| status(plug, "Available") }
  end

  # Waits for cars for ever. About one charger in three is busy at any time.
  def live
    sleep rand(0..15)
    charge if rand < 0.35
    loop do
      idle(rand(120..360))
      charge
    end
  end

  def status(plug, value)
    call("StatusNotification", connectorId: plug, status: value, errorCode: "NoError", timestamp: now)
  end

  def call(action, payload = {})
    id = SecureRandom.uuid
    send_frame([ 2, id, action, payload ])
    answer_to(id)
  end

  def send_frame(frame)
    @socket.send_text(JSON.generate(frame))
    @socket.flush
  end

  def answer_to(id)
    Async::Task.current.with_timeout(15) do
      loop do
        message = @socket.read or raise EOFError, "connection closed"
        type, answered, body = JSON.parse(message.buffer)
        next unless answered == id
        raise Refused, "gateway answered #{body}" unless type == 3

        break body
      end
    end
  end

  private

  def idle(seconds)
    (seconds / @heartbeat).times do
      sleep @heartbeat
      call("Heartbeat")
    end
  end

  def charge
    plug = rand(1..@plugs)
    card = CARDS.sample
    status(plug, "Preparing")
    return status(plug, "Available") unless call("Authorize", idTag: card).dig("idTagInfo", "status") == "Accepted"

    started = call("StartTransaction", connectorId: plug, idTag: card, meterStart: @meter, timestamp: now)
    transaction = started.fetch("transactionId")
    if started.dig("idTagInfo", "status") == "Accepted"
      status(plug, "Charging")
      deliver(plug, transaction)
      status(plug, "Finishing")
    end
    sleep 5
    call("StopTransaction", transactionId: transaction, meterStop: @meter, timestamp: now)
    status(plug, "Available")
  end

  def deliver(plug, transaction)
    power = (@max_power_w * rand(0.55..0.9)).round
    rand(6..18).times do
      sleep READING_SECONDS
      @meter += (power * READING_SECONDS / 3600.0).round
      call("MeterValues", connectorId: plug, transactionId: transaction, meterValue: [ { timestamp: now, sampledValue: [
        { value: @meter.to_s, measurand: "Energy.Active.Import.Register", unit: "Wh" },
        { value: power.to_s, measurand: "Power.Active.Import", unit: "W" }
      ] } ])
    end
  end

  def now = Time.now.utc.iso8601(3)
end
