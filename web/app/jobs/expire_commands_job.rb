# Run 30 seconds after a command; the every-minute job catches any this one misses.
class ExpireCommandsJob < ApplicationJob
  def perform
    charger_ids = Commands::Expire.call
    Network::Broadcast.call(*charger_ids) if charger_ids.any?
  end
end
