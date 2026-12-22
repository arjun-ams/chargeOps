module Ocpp
  module Handlers
    class StopTransaction
      def self.call(charger, message)
        session = SessionLookup.call(charger, message.payload["transactionId"])
        if session
          # The session and its bill are saved together, or neither is.
          session.with_lock { close(session, message.payload) }
        else
          # Still accepted, or the charger would keep sending it.
          Rails.logger.warn("#{charger.identity} stopped an unknown charge: #{message.payload['transactionId'].inspect}")
        end
        {}
      end

      def self.close(session, payload)
        # A second stop changes nothing. A late one replaces the estimate made for a missing stop.
        late = session.review_reason == "missing_stop" && session.stop_reason.nil?
        return unless session.status == "active" || late || (session.status == "rejected" && session.end_wh.nil?)

        end_wh = Integer(payload.fetch("meterStop"))
        # Figures that change after a person checked them need checking again.
        session.assign_attributes(reviewed_at: nil, reviewed_by_id: nil) if late && end_wh != session.end_wh
        session.end_wh = end_wh
        session.ended_at = Time.iso8601(payload.fetch("timestamp"))
        session.stop_reason = payload["reason"].presence || "Local"
        if session.status != "rejected"
          session.status = "completed"
          if end_wh < session.start_wh
            session.review_reason = "meter_went_backwards"
          elsif end_wh > session.latest_wh
            session.latest_wh = end_wh
            session.energy_increased_at = session.ended_at
          end
        end
        session.save!
        Billing::CreateBill.call(session)
      end
      private_class_method :close
    end
  end
end
