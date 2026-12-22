# What happens to a change the AI asked for: a person approves or declines it, or time runs out.
module Actions
  class NotPossible < StandardError; end

  STREAM = "approvals"
  # An answered card stays this long, so people see what happened.
  SHOWN_FOR = 10.minutes

  def self.cards
    PendingAction.includes(:charger, :requested_by, :command).where(created_at: SHOWN_FOR.ago..).order(id: :desc).to_a
  end

  # Never allowed to fail the thing that caused it.
  def self.broadcast
    html = ApplicationController.render(ApprovalCardsComponent.new(cards), layout: false)
    Turbo::StreamsChannel.broadcast_replace_to(STREAM, target: "approval-cards", html: html)
  rescue StandardError => error
    Rails.logger.error("Live update of approval cards failed: #{error.class}: #{error.message}")
  end

  # Moves a waiting request to its ending. Locked, so only one answer counts.
  def self.settle(action, attributes)
    action.with_lock do
      unless action.current_status == "pending"
        raise NotPossible, "That request is already #{action.current_status}."
      end

      action.update!(attributes)
    end
  end
end
