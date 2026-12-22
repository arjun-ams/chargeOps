module Gateway
  # One charger's connection: reads its messages and sends back the replies.
  class Connection
    MAX_MESSAGE_BYTES = 64 * 1024

    CALL = 2
    RESULT = 3
    ERROR = 4

    attr_reader :charger, :id

    def initialize(socket:, charger:, bus:, reply_timeout:, poll_interval:)
      @socket = socket
      @charger = charger
      @bus = bus
      @reply_timeout = reply_timeout
      @poll_interval = poll_interval
      @id = SecureRandom.uuid
      @write_lock = Mutex.new
    end

    def run
      publish(Bus::INBOUND, "connected")
      log("connected")
      yield if block_given?

      while (message = @socket.read)
        receive(message.buffer)
      end
    rescue Bus::Unavailable => error
      log("redis_unavailable", error: error.message)
    rescue EOFError, IOError, SystemCallError, Protocol::WebSocket::Error => error
      log("connection_lost", error: error.class.name)
    ensure
      disconnected
    end

    def send_command(message_id, action, payload)
      log("command_sent", action: action, message_id: message_id)
      write(JSON.generate([ CALL, message_id, action, payload ]))
    end

    def close
      log("replaced")
      @socket.close
    rescue IOError, SystemCallError => error
      log("close_failed", error: error.class.name)
    end

    private

    def receive(text)
      return log("message_rejected", reason: "too big") if text.bytesize > MAX_MESSAGE_BYTES

      type, message_id, *rest = parse(text)
      return log("message_rejected", reason: "not OCPP") unless message_id.is_a?(String) && message_id.length.between?(1, 64)

      case type
      when CALL then call(message_id, *rest)
      when RESULT then command_answer("result", message_id, rest.first)
      when ERROR then command_answer("error", message_id, rest)
      else log("message_rejected", reason: "unknown type")
      end
    end

    def parse(text)
      frame = JSON.parse(text)
      frame.is_a?(Array) ? frame : []
    rescue JSON::ParserError
      []
    end

    def call(message_id, action = nil, payload = nil, *)
      unless action.is_a?(String) && payload.is_a?(Hash)
        return send_error(message_id, "FormationViolation", "Not a valid call")
      end

      publish(Bus::INBOUND, "call", message_id: message_id, action: action, payload: payload)
      # Waits separately, so reading carries on meanwhile.
      Async { deliver_reply(message_id) }
    rescue Bus::Unavailable => error
      log("redis_unavailable", error: error.message, message_id: message_id)
      send_error(message_id, "InternalError", "Try again")
    end

    def command_answer(type, message_id, payload)
      publish(Bus::RESULTS, type, message_id: message_id, payload: payload)
    rescue Bus::Unavailable => error
      log("redis_unavailable", error: error.message, message_id: message_id)
    end

    def deliver_reply(message_id)
      deadline = now + @reply_timeout

      while now < deadline
        reply = @bus.take_reply(@charger, @id, message_id)
        return write(reply) if reply

        sleep @poll_interval
      end

      log("reply_timeout", message_id: message_id)
      send_error(message_id, "InternalError", "No reply yet")
    rescue Bus::Unavailable => error
      log("redis_unavailable", error: error.message, message_id: message_id)
      send_error(message_id, "InternalError", "Try again")
    end

    def send_error(message_id, code, description)
      write(JSON.generate([ ERROR, message_id, code, description, {} ]))
    end

    def write(text)
      @write_lock.synchronize do
        @socket.send_text(text)
        @socket.flush
      end
    rescue IOError, SystemCallError, Protocol::WebSocket::Error => error
      log("send_failed", error: error.class.name)
    end

    # "at" is when the gateway got the message, however long it then waits.
    def publish(stream, type, message_id: "", action: "", payload: nil)
      @bus.add(stream, {
        "type" => type, "charger" => @charger, "connection" => @id, "at" => Time.now.utc.iso8601(3),
        "msg_id" => message_id, "action" => action, "payload" => payload.nil? ? "" : JSON.generate(payload)
      })
    end

    def disconnected
      publish(Bus::INBOUND, "disconnected")
      log("disconnected")
    rescue Bus::Unavailable => error
      log("disconnect_not_saved", error: error.message)
    end

    def now = Process.clock_gettime(Process::CLOCK_MONOTONIC)

    def log(event, **details)
      Gateway.log(event, charger: @charger, connection: @id, **details)
    end
  end
end
