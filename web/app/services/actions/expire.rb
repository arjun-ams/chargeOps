module Actions
  class Expire
    def self.call
      expired = PendingAction.where(status: "pending", expires_at: ..Time.current).to_a.select do |action|
        action.with_lock do
          next false unless action.status == "pending"

          action.update!(status: "expired")
          AuditLog.record!(action: "action.expired", subject: action, actor: nil, source: "system")
        end
      end
      Actions.broadcast if expired.any?
    end
  end
end
