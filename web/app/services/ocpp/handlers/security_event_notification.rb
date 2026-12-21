module Ocpp
  module Handlers
    # The simulator sends this at start. Nothing is kept.
    class SecurityEventNotification
      def self.call(_charger, _message) = {}
    end
  end
end
