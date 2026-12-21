module Ocpp
  module Handlers
    class BootNotification
      HEARTBEAT_SECONDS = 20

      def self.call(charger, payload)
        charger.update!(
          vendor: payload.fetch("chargePointVendor"),
          model: payload.fetch("chargePointModel"),
          serial_number: payload["chargePointSerialNumber"].presence,
          firmware_version: payload["firmwareVersion"].presence
        )
        { status: "Accepted", currentTime: Time.now.utc.iso8601(3), interval: HEARTBEAT_SECONDS }
      end
    end
  end
end
