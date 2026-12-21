module Ocpp
  module Handlers
    class BootNotification
      HEARTBEAT_SECONDS = 20

      def self.call(charger, message)
        payload = message.payload
        charger.update!(
          vendor: payload.fetch("chargePointVendor"),
          model: payload.fetch("chargePointModel"),
          serial_number: payload["chargePointSerialNumber"].presence,
          firmware_version: payload["firmwareVersion"].presence
        )
        # Read twice, a message still adds one diary row.
        ChargerEvent.find_or_create_by!(charger_id: charger.id, kind: "boot", occurred_at: message.received_at)
        { status: "Accepted", currentTime: Time.now.utc.iso8601(3), interval: HEARTBEAT_SECONDS }
      end
    end
  end
end
