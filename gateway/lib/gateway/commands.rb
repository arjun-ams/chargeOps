module Gateway
  # Passes Rails' commands to chargers connected here, and drops those that expired.
  # The answers come back through Connection into ocpp:results.
  class Commands
    INTERVAL = 0.1

    def initialize(bus:, connections:)
      @bus = bus
      @connections = connections
    end

    # Starts the reader once. It is transient: it never keeps the gateway from stopping.
    def start
      return if @task&.running?

      # Only commands from now on: an old one must not reach a charger later.
      @last ||= @bus.last_command_id
      @task = Async(transient: true) { loop { tick } }
    rescue Bus::Unavailable => error
      Gateway.log("redis_unavailable", error: error.message)
    end

    private

    def tick
      @bus.commands_after(@last).each do |id, command|
        @last = id
        deliver(command)
      end
      sleep INTERVAL
    rescue Bus::Unavailable => error
      Gateway.log("redis_unavailable", error: error.message)
      sleep 1
    rescue StandardError => error
      Gateway.log("command_failed", error: "#{error.class}: #{error.message}")
    end

    def deliver(command)
      connection = @connections[command["charger"]]
      return unless connection

      if Time.iso8601(command.fetch("expires_at")) < Time.now
        Gateway.log("command_expired", charger: command["charger"], message_id: command["msg_id"])
      else
        connection.send_command(command.fetch("msg_id"), command.fetch("action"), JSON.parse(command.fetch("payload")))
      end
    end
  end
end
