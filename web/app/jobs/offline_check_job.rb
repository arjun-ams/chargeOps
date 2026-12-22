# Every minute: find what went quiet.
class OfflineCheckJob < ApplicationJob
  def perform
    # A safety net in case an earlier copy of the logins failed.
    Gateway::SyncChargers.call
    Commands::Expire.call
    Actions::Expire.call
    # Catches up if the computer was off at 08:00.
    MorningBriefingJob.perform_later if Briefings.due?

    if Ocpp::Backlog.behind?
      Rails.logger.warn("Consumer is behind, so no charger is marked offline")
      Alerts::Open.call(kind: "consumer_behind")
    else
      Alerts::Resolve.call(Alert.where(kind: "consumer_behind"))
      Network::MarkSilentOffline.call
      ChargingSessions::CloseAbandoned.call
      Alerts::Check.call
      # Redrawn each minute, so power that stopped flowing and "last seen" do not go stale.
      Network::Broadcast.call(*Charger.ids)
    end
  end
end
