# A status is always colour, icon and word together.
class StatusBadgeComponent < ViewComponent::Base
  BADGES = {
    "Available" => [ "Available", "text-ok", "✓" ],
    "Preparing" => [ "Plugged in, not charging yet", "text-warn", "◔" ],
    "Charging" => [ "Charging", "text-accent", "⚡" ],
    "SuspendedEVSE" => [ "Paused by charger", "text-warn", "❚❚" ],
    "SuspendedEV" => [ "Paused by car", "text-warn", "❚❚" ],
    "Finishing" => [ "Finishing, still plugged in", "text-warn", "◔" ],
    "Reserved" => [ "Reserved", "text-warn", "◆" ],
    "Unavailable" => [ "Out of service", "text-off", "⊘" ],
    "Faulted" => [ "Fault", "text-bad", "⚠" ],
    "Offline" => [ "Offline", "text-off", "○" ],
    "active" => [ "Active", "text-ok", "✓" ],
    "blocked" => [ "Blocked", "text-bad", "⊘" ]
  }.freeze

  def initialize(status)
    @word, @colour, @icon = BADGES.fetch(status)
  end

  def call
    tag.span(class: "inline-flex items-center gap-1.5 font-semibold #{@colour}") do
      tag.span(@icon, "aria-hidden": true) + " " + @word
    end
  end
end
