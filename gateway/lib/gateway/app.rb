module Gateway
  # The web entry point: /up, and /ocpp/<charger ID> for WebSockets.
  class App
    PROTOCOL = "ocpp1.6"

    # Refuses oversized frames before they are read into memory.
    module SmallFrames
      def read_frame(maximum = Connection::MAX_MESSAGE_BYTES) = super(maximum)
    end

    class Socket < Async::WebSocket::Connection
      def initialize(framer, ...)
        framer.extend(SmallFrames)
        super
      end
    end

    attr_reader :connections

    def initialize(bus:, reply_timeout: 5, poll_interval: 0.05)
      @bus = bus
      @login = Login.new(bus)
      @connections = Connections.new
      @commands = Commands.new(bus: bus, connections: @connections)
      @timing = { reply_timeout: reply_timeout, poll_interval: poll_interval }
    end

    def call(env)
      path = env["PATH_INFO"]
      return [ 200, { "content-type" => "text/plain" }, [ "ok" ] ] if path == "/up"

      charger = path[%r{\A/ocpp/([A-Z0-9_-]+)\z}, 1]
      return [ 404, {}, [] ] unless charger
      return refuse(400, charger, "not an ocpp1.6 WebSocket") unless ocpp_websocket?(env)
      return refuse(401, charger, "login failed") unless @login.call(charger, env["HTTP_AUTHORIZATION"])

      accept(env, charger)
    rescue Bus::Unavailable
      refuse(503, charger, "Redis unavailable")
    end

    private

    def ocpp_websocket?(env)
      Async::WebSocket::Adapters::Rack.websocket?(env) &&
        env["HTTP_SEC_WEBSOCKET_PROTOCOL"].to_s.split(",").map(&:strip).include?(PROTOCOL)
    end

    def accept(env, charger)
      @commands.start
      Async::WebSocket::Adapters::Rack.open(env, protocols: [ PROTOCOL ], handler: Socket) do |socket|
        connection = Connection.new(socket: socket, charger: charger, bus: @bus, **@timing)
        # Registered only once Redis has the "connected" event, so Rails hears of it first.
        connection.run { @connections.add(connection) }
      ensure
        @connections.remove(connection) if connection
      end
    end

    def refuse(status, charger, reason)
      Gateway.log("refused", charger: charger, status: status, reason: reason)
      headers = status == 401 ? { "www-authenticate" => 'Basic realm="ocpp"' } : {}
      [ status, headers, [] ]
    end
  end
end
