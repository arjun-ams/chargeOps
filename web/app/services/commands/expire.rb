module Commands
  # No answer in time. Returns the IDs of the chargers concerned.
  class Expire
    def self.call
      due = Command.where(status: "sending", expires_at: ..Time.current)
      charger_ids = due.distinct.pluck(:charger_id)
      due.update_all(status: "timed_out", updated_at: Time.current)
      charger_ids
    end
  end
end
