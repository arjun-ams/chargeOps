module Commands
  # Saves what a charger answered. A late answer replaces Timed out; a repeat changes nothing.
  class Answer
    YES = %w[ Accepted Unlocked ].freeze

    # "fields" is one entry of ocpp:results. Returns the charger's ID when something changed.
    def self.call(fields)
      command = Command.joins(:charger).where(chargers: { identity: fields["charger"] })
        .find_by(message_id: fields["msg_id"])
      unless command
        Rails.logger.warn("#{fields['charger']} answered a command we did not send: #{fields['msg_id']}")
        return
      end

      payload = JSON.parse(fields["payload"].presence || "null")
      # An error answer arrives as [code, description, details].
      word = fields["type"] == "result" ? payload.to_h["status"] : Array(payload).first
      status = fields["type"] == "result" && YES.include?(word) ? "accepted" : "rejected"

      changed = Command.where(id: command.id, status: %w[ sending timed_out ])
        .update_all(status: status, charger_answer: word.to_s.first(60), answered_at: Time.current, updated_at: Time.current)
      command.charger_id if changed.positive?
    end
  end
end
