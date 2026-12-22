module Alerts
  # Redraws open screens once the change is saved, without holding up the caller.
  def self.changed
    ActiveRecord.after_all_transactions_commit do
      BroadcastAlertsJob.perform_later
    rescue StandardError => error
      Rails.logger.error("Could not queue the notification update: #{error.class}: #{error.message}")
    end
  end
end
