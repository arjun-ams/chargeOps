module Ocpp
  # What OCPP should say about a card: Accepted, Blocked, or Invalid when unknown.
  class CardCheck
    Result = Data.define(:code, :status, :customer_id) do
      def accepted? = status == "Accepted"
    end

    def self.call(id_tag)
      code = id_tag.to_s.strip.upcase
      tag = IdTag.find_by(code: code)
      status = if tag.nil? then "Invalid"
      else tag.status == "active" ? "Accepted" : "Blocked"
      end

      Result.new(code:, status:, customer_id: tag&.customer_id)
    end
  end
end
