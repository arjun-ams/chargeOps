module Actions
  class Decline
    def self.call(action, by:)
      Actions.settle(action, status: "declined")
      AuditLog.record!(action: "action.declined", subject: action, actor: by)
    ensure
      Actions.broadcast
    end
  end
end
