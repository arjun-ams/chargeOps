module Ocpp
  module Handlers
    # "Last seen" is updated for every message, so only the time is returned here.
    class Heartbeat
      def self.call(_charger, _message) = { currentTime: Time.now.utc.iso8601(3) }
    end
  end
end
