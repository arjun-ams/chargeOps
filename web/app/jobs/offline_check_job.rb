# Every minute: find what went quiet.
class OfflineCheckJob < ApplicationJob
  def perform
    # A safety net in case an earlier copy of the logins failed.
    Gateway::SyncChargers.call

    if Ocpp::Backlog.behind?
      Rails.logger.warn("Consumer is behind, so no charger is marked offline")
    else
      Network::MarkSilentOffline.call
      ChargingSessions::CloseAbandoned.call
      # Redrawn each minute, so power that stopped flowing and "last seen" do not go stale.
      Network::Broadcast.call(*Charger.ids)
    end
  end
end
