# Phase 2 check against the running system: the same StartTransaction sent twice through the
# gateway gives one transaction ID. FLEET's first charger is used. Run: bash simulator/repeat.sh
require "async"
require_relative "charger"

identity, plugs, max_power_w = ENV.fetch("FLEET").split(",").first.split(":")
charger = FleetCharger.new(identity, plugs: Integer(plugs), max_power_w: Integer(max_power_w), secret: ENV.fetch("SIM_SECRET"))

Sync do
  charger.connect do
    charger.boot
    start = { connectorId: 1, idTag: "RFID-123", meterStart: 1000, timestamp: Time.now.utc.iso8601(3) }
    frame = [ 2, "repeat-#{SecureRandom.hex(4)}", "StartTransaction", start ]
    ids = 2.times.map do
      charger.send_frame(frame)
      charger.answer_to(frame[1]).fetch("transactionId")
    end
    charger.call("StopTransaction", transactionId: ids.first, meterStop: 1500, timestamp: Time.now.utc.iso8601(3))

    puts "#{identity}: sent the same start twice, got transaction IDs #{ids.join(' and ')}"
    abort "FAILED: a repeated start made a second session" unless ids.uniq.size == 1 && ids.first.positive?
    puts "PASSED: one session"
  end
end
