module Ocpp
  module Handlers
    class StatusNotification
      def self.call(charger, message)
        payload = message.payload
        number = Integer(payload.fetch("connectorId"))
        # Connector 0 means the charger as a whole.
        target = number.zero? ? charger : Connector.find_by(charger_id: charger.id, number: number)
        if target
          save(charger, target, message)
        else
          Rails.logger.warn("#{charger.identity} reported a plug it does not have: #{number}")
        end
        {}
      end

      # Only a change is written, so a repeat adds no diary row.
      def self.save(charger, target, message)
        status = message.payload.fetch("status")
        error_code = message.payload["errorCode"].presence
        error_code = nil if error_code == "NoError"
        return if target.status == status && target.error_code == error_code

        connector = target if target.is_a?(Connector)
        ActiveRecord::Base.transaction do
          target.status_changed_at = message.received_at if connector
          target.update!(status: status, error_code: error_code)
          ChargerEvent.create!(charger: charger, connector: connector, kind: "status", status: status,
            error_code: error_code, vendor_error_code: message.payload["vendorErrorCode"].presence,
            occurred_at: message.received_at)
          alert(charger, connector, status, error_code)
        end
      end
      def self.alert(charger, connector, status, error_code)
        if status == "Faulted"
          Alerts::Open.call(kind: "fault", charger: charger, connector: connector, error_code: error_code)
        else
          Alerts::Resolve.call(Alert.where(kind: "fault", charger_id: charger.id, connector_id: connector&.id))
        end
      end
      private_class_method :save, :alert
    end
  end
end
