module Ocpp
  module Handlers
    class Authorize
      def self.call(_charger, message)
        { idTagInfo: { status: CardCheck.call(message.payload.fetch("idTag")).status } }
      end
    end
  end
end
