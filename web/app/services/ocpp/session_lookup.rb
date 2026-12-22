module Ocpp
  # A transaction ID only counts for the charger the session belongs to.
  class SessionLookup
    def self.call(charger, transaction_id)
      return if transaction_id.nil?

      ChargingSession.where(connector_id: Connector.where(charger_id: charger.id).select(:id)).find_by(id: transaction_id)
    end
  end
end
