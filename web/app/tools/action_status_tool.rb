class ActionStatusTool < BaseTool
  self.description = "Says whether a requested action was approved, declined or expired, and what the charger answered."
  input :request_id, "The number reset_charger returned", required: true

  private

  def perform
    action = PendingAction.includes(:charger, :command).find_by(id: self[:request_id])
    raise Refused, "Request #{self[:request_id]} was not found." unless action

    { request_id: action.id, charger: action.charger.identity, type: action.payload["type"],
      status: action.current_status, expires_at: stamp(action.expires_at),
      charger_answer: action.command&.status }
  end
end
