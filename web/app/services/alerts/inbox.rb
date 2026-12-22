module Alerts
  # One person's view of the alerts. Read is personal; acknowledged is for the team.
  class Inbox
    attr_reader :user

    def initialize(user)
      @user = user
    end

    def unread_count = @unread_count ||= Alert.opened_after(user.alerts_seen_at).count

    # Newest first, so anything unread is at the top.
    def latest(limit) = Alert.includes(:charger, :connector, :acknowledged_by).order(opened_at: :desc, id: :desc).limit(limit).to_a
  end
end
