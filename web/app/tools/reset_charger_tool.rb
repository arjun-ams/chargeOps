# Only asks. A person approves or declines the request in the console.
class ResetChargerTool < BaseTool
  self.description = "Asks a person to approve restarting a charger. It sends nothing by itself."
  self.roles = %w[ admin operator ].freeze
  input :charger, "Charger ID such as KR-12", required: true
  input :type, "Soft restarts the software, Hard the whole charger", required: true, values: %w[ Soft Hard ]
  input :reason, "Why the restart is needed", required: true

  private

  def perform
    charger = find_charger([])
    raise Refused, "#{charger.identity} is offline, so it cannot be restarted." unless charger.online?

    action = charger.with_lock do
      PendingAction.waiting.find_by(charger_id: charger.id) || ask(charger)
    end
    Actions.broadcast

    { request_id: action.id, status: action.current_status, expires_at: stamp(action.expires_at),
      note: "Nothing has been sent. A person must approve this request." }
  end

  def ask(charger)
    action = PendingAction.create!(charger: charger, requested_by: user, payload: { "type" => self[:type] },
      reason: self[:reason].truncate(500), expires_at: PendingAction::LIFETIME.from_now)
    ExpireActionsJob.set(wait_until: action.expires_at).perform_later
    action
  end
end
