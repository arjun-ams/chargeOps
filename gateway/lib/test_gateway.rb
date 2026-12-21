# Tiny test gateway for Phase 0: holds a charger's WebSocket open and logs it.
# No OCPP logic, no login and no Redis yet; those are Phase 2.
require "async/websocket/adapters/rack"
require "json"
require "time"

class TestGateway
  def call(env)
    path = env["PATH_INFO"]
    return [ 200, { "content-type" => "text/plain" }, [ "ok" ] ] if path == "/up"

    charger = path[%r{\A/ocpp/([\w-]+)\z}, 1]
    return [ 404, {}, [] ] unless charger

    Async::WebSocket::Adapters::Rack.open(env, protocols: [ "ocpp1.6" ]) do |connection|
      log(charger, "connected")
      while (message = connection.read)
        log(charger, "received #{message.buffer.bytesize} bytes")
      end
    ensure
      log(charger, "disconnected")
    end || [ 400, {}, [ "WebSocket only" ] ]
  end

  private

  def log(charger, text)
    $stdout.puts(JSON.generate(at: Time.now.utc.iso8601, charger: charger, event: text))
    $stdout.flush
  end
end
