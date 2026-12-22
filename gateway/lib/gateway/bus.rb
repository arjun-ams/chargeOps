module Gateway
  # The only part of the gateway that talks to Redis.
  class Bus
    Unavailable = Class.new(StandardError)

    CHARGERS = "ocpp:chargers"
    INBOUND = "ocpp:inbound"
    RESULTS = "ocpp:results"
    COMMANDS = "ocpp:commands"
    # Old entries are trimmed, so a long consumer outage cannot fill the disk.
    STREAM_LIMIT = 100_000

    def initialize(url)
      @redis = Redis.new(url: url, timeout: 1, reconnect_attempts: 1)
    end

    def password_hash(charger)
      guard { @redis.hget(CHARGERS, charger) }
    end

    def add(stream, fields)
      guard { @redis.xadd(stream, fields, maxlen: STREAM_LIMIT, approximate: true) }
    end

    # Rails leaves the whole reply frame here. It is read once and removed.
    def take_reply(charger, connection_id, message_id)
      guard { @redis.getdel("ocpp:reply:#{charger}:#{connection_id}:#{message_id}") }
    end

    def last_command_id
      guard { @redis.xrevrange(COMMANDS, "+", "-", count: 1).dig(0, 0) || "0-0" }
    end

    def commands_after(id)
      guard { @redis.xrange(COMMANDS, "(#{id}", "+") }
    end

    private

    def guard
      yield
    rescue Redis::BaseError => error
      raise Unavailable, error.message
    end
  end
end
