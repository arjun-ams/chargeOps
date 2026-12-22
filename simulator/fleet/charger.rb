require "async"
require "async/http/endpoint"
require "async/queue"
require "async/semaphore"
require "async/websocket/client"
require "json"
require "openssl"
require "securerandom"
require "time"

# One pretend OCPP 1.6J charger. It sends its own messages and answers our commands.
class FleetCharger
  CARDS = (123..132).map { |number| "RFID-#{number}" }
  READING_SECONDS = 10

  class Refused < StandardError; end

  def initialize(identity, plugs:, max_power_w:, secret:, silent: false, url: "http://gateway:9000/ocpp/")
    @identity = identity
    @plugs = plugs
    @max_power_w = max_power_w
    @password = OpenSSL::HMAC.hexdigest("SHA256", secret, identity)[0, 40]
    # A silent charger ignores commands, so a time-out can be seen.
    @silent = silent
    @url = url + identity
    @meter = rand(1_000..50_000)
  end

  # Runs the block while reading the socket; returns when the block ends.
  def connect
    headers = [ [ "authorization", "Basic #{[ "#{@identity}:#{@password}" ].pack('m0')}" ] ]
    Async::WebSocket::Client.connect(Async::HTTP::Endpoint.parse(@url), headers: headers, protocols: [ "ocpp1.6" ]) do |socket|
      @socket = socket
      @waiting = {}
      @one_at_a_time = Async::Semaphore.new(1)
      # Plug => the charge on it.
      @charges = {}
      @finished = false
      @failure = nil
      work = Async { run_block { yield self } }
      read_messages
    ensure
      work&.stop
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
    Async { loop { sleep(@heartbeat); call("Heartbeat") } }
    sleep rand(0..15)
    charge(free_plug) if rand < 0.35
    loop do
      sleep rand(120..360)
      charge(free_plug)
    end
  end

  def status(plug, value)
    call("StatusNotification", connectorId: plug, status: value, errorCode: "NoError", timestamp: now)
  end

  def call(action, payload = {})
    @one_at_a_time.acquire { exchange([ 2, SecureRandom.uuid, action, payload ]) }
  end

  def exchange(frame)
    queue = @waiting[frame[1]] = Async::Queue.new
    send_frame(frame)
    type, body = Async::Task.current.with_timeout(15) { queue.dequeue }
    raise Refused, "gateway answered #{body}" unless type == 3

    body
  ensure
    @waiting.delete(frame[1])
  end

  private

  def run_block
    yield
    @finished = true
  rescue StandardError => error
    @failure = error
  ensure
    @socket.close if @finished || @failure
  end

  def read_messages
    commands = []
    while (message = @socket.read)
      type, id, *rest = JSON.parse(message.buffer)
      if type == 2
        commands << Async { obey(id, *rest) }
      else
        @waiting[id]&.enqueue([ type, rest.first ])
      end
    end
    raise @failure if @failure
    raise EOFError, "connection closed" unless @finished
  ensure
    commands&.each(&:stop)
  end

  def send_frame(frame)
    @socket.send_text(JSON.generate(frame))
    @socket.flush
  end

  def answer(id, status) = send_frame([ 3, id, { status: status } ])

  def obey(id, action, payload)
    return if @silent

    case action
    when "RemoteStartTransaction"
      plug = payload["connectorId"]
      return answer(id, "Rejected") unless (1..@plugs).cover?(plug) && !@charges[plug]

      answer(id, "Accepted")
      sleep 2
      charge(plug, payload.fetch("idTag"))
    when "RemoteStopTransaction"
      running = @charges.values.find { |charge| charge[:transaction] == payload["transactionId"] }
      answer(id, running ? "Accepted" : "Rejected")
      running[:stop] = true if running
    when "UnlockConnector"
      answer(id, "Unlocked")
      @charges[payload["connectorId"]]&.store(:stop, true)
    when "Reset"
      answer(id, "Accepted")
      restart
    else
      send_frame([ 4, id, "NotImplemented", "#{action} is not supported", {} ])
    end
  end

  # Ends the charges properly, then drops the connection; run.rb connects again.
  def restart
    @charges.each_value { |charge| charge[:stop] = true }
    sleep 1 while @charges.any?
    @socket.close
  end

  def free_plug = (1..@plugs).to_a.shuffle.find { |plug| !@charges[plug] }

  def charge(plug, card = CARDS.sample)
    return unless plug && !@charges[plug]

    running = @charges[plug] = { stop: false }
    status(plug, "Preparing")
    return status(plug, "Available") unless call("Authorize", idTag: card).dig("idTagInfo", "status") == "Accepted"

    started = call("StartTransaction", connectorId: plug, idTag: card, meterStart: @meter, timestamp: now)
    running[:transaction] = started.fetch("transactionId")
    if started.dig("idTagInfo", "status") == "Accepted"
      status(plug, "Charging")
      deliver(plug, running)
      status(plug, "Finishing")
    end
    sleep 3
    call("StopTransaction", transactionId: running[:transaction], meterStop: @meter, timestamp: now)
    status(plug, "Available")
  ensure
    @charges.delete(plug) if running && @charges[plug].equal?(running)
  end

  def deliver(plug, running)
    power = (@max_power_w * rand(0.55..0.9)).round
    rand(6..18).times do
      READING_SECONDS.times do
        return if running[:stop]

        sleep 1
      end
      @meter += (power * READING_SECONDS / 3600.0).round
      call("MeterValues", connectorId: plug, transactionId: running[:transaction], meterValue: [ { timestamp: now, sampledValue: [
        { value: @meter.to_s, measurand: "Energy.Active.Import.Register", unit: "Wh" },
        { value: power.to_s, measurand: "Power.Active.Import", unit: "W" }
      ] } ])
    end
  end

  def now = Time.now.utc.iso8601(3)
end
