module Actions
  # The only way an AI's request reaches a charger.
  class Approve
    def self.call(action, by:)
      Actions.settle(action, status: "approved", approved_by: by, approved_at: Time.current)
      send_command(action, by)
      AuditLog.record!(action: "action.approved", subject: action, actor: by)
    ensure
      Actions.broadcast
    end

    def self.send_command(action, by)
      charger = Charger.includes(:connectors).find(action.charger_id)
      command = Commands::Send.call(charger: charger, user: by, kind: "reset", reset_type: action.payload["type"], source: "ai")
      action.update!(command: command)
    rescue Commands::NotPossible => error
      # Nothing was sent, so the request waits again.
      action.update!(status: "pending", approved_by: nil, approved_at: nil)
      raise NotPossible, error.message
    end
    private_class_method :send_command
  end
end
