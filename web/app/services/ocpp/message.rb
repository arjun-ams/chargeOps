module Ocpp
  # One entry the gateway put in ocpp:inbound.
  Message = Data.define(:type, :charger, :connection_id, :received_at, :message_id, :action, :payload) do
    def self.from(fields)
      new(
        type: fields.fetch("type"),
        charger: fields.fetch("charger"),
        connection_id: fields.fetch("connection"),
        received_at: Time.iso8601(fields.fetch("at")),
        message_id: fields["msg_id"].to_s,
        action: fields["action"].to_s,
        payload: fields["payload"].present? ? JSON.parse(fields["payload"]) : {}
      )
    end

    def call? = type == "call"
  end
end
