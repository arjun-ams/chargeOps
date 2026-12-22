# Run when a request's 5 minutes end; the every-minute job catches any this one misses.
class ExpireActionsJob < ApplicationJob
  def perform = Actions::Expire.call
end
