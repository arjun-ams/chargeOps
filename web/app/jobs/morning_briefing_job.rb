# At 08:00, or as soon as the app runs again after it.
class MorningBriefingJob < ApplicationJob
  limits_concurrency to: 1, key: "morning_briefing"

  def perform
    return unless Briefings.due? && Briefings::Write.call

    Briefings.broadcast
  end
end
