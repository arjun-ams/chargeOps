# The morning briefing: written once a day, from 08:00.
module Briefings
  HOUR = 8

  def self.due?
    Time.current.hour >= HOUR && !DailySummary.exists?(day: Time.zone.today)
  end

  # Puts the card on any Home page that is open. Never allowed to fail the job.
  def self.broadcast
    html = ApplicationController.render(BriefingCardComponent.new(DailySummary.today), layout: false)
    Turbo::StreamsChannel.broadcast_replace_to(Network::Broadcast::HOME, target: "briefing", html: html)
  rescue StandardError => error
    Rails.logger.error("Live update of the briefing failed: #{error.class}: #{error.message}")
  end
end
