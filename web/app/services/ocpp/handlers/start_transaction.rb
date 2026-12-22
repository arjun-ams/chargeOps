module Ocpp
  module Handlers
    class StartTransaction
      def self.call(charger, message)
        payload = message.payload
        card = CardCheck.call(payload.fetch("idTag"))
        number = Integer(payload.fetch("connectorId"))
        connector = Connector.find_by(charger_id: charger.id, number: number)
        unless connector
          Rails.logger.warn("#{charger.identity} started a charge on a plug it does not have: #{number}")
          return reply(0, "Invalid")
        end

        # The same plug, card and start time is the same charge, whatever the message ID.
        key = { connector_id: connector.id, id_tag_code: card.code, started_at: Time.iso8601(payload.fetch("timestamp")) }
        session = ChargingSession.find_by(key) || start(charger, connector, card, key, Integer(payload.fetch("meterStart")))

        reply(session.id, status_for(session, card))
      end

      # A rejected session stays refused, even if the card was unblocked meanwhile.
      def self.status_for(session, card)
        return "Accepted" unless session.status == "rejected"

        card.accepted? ? "Blocked" : card.status
      end

      def self.start(charger, connector, card, key, meter_start)
        tariff = Tariff.find_by!(site_id: charger.site_id)

        ActiveRecord::Base.transaction do
          ChargingSessions::CloseUnfinished.call(connector, before: key[:started_at])
          ChargingSession.create!(
            connector: connector, customer_id: card.customer_id, id_tag_code: card.code,
            status: card.accepted? ? "active" : "rejected", started_at: key[:started_at],
            start_wh: meter_start, latest_wh: meter_start, energy_increased_at: key[:started_at],
            rate_paise_per_kwh: tariff.rate_paise_per_kwh, session_fee_paise: tariff.session_fee_paise
          )
        end
      end

      def self.reply(transaction_id, status) = { transactionId: transaction_id, idTagInfo: { status: status } }
      private_class_method :status_for, :start, :reply
    end
  end
end
