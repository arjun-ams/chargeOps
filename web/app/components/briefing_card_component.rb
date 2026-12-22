# Today's briefing on Home, with the numbers it was written from. Empty until there is one.
class BriefingCardComponent < ViewComponent::Base
  def initialize(summary)
    @summary = summary
  end

  def early? = Time.current.hour < Briefings::HOUR

  def figures
    stats = @summary.stats
    [ [ "Faults", stats["faults"] ], [ "Offline drops", stats["offline_drops"] ], [ "Stuck charges", stats["stuck_charges"] ],
      [ "Charges", stats["charges_finished"] ], [ "Energy (kWh)", stats["kwh_billed"] ], [ "Revenue", stats["revenue"] ] ]
  end

  erb_template <<~ERB
    <div id="briefing" class="<%= "hidden" unless @summary || early? %>">
      <% if early? && !@summary %>
        <p class="card text-muted">Today's briefing arrives at 08:00.</p>
      <% end %>
      <% if @summary %>
        <section class="card flex flex-col gap-3" aria-labelledby="briefing-title">
          <h2 id="briefing-title" class="text-base font-bold">Morning briefing, <%= l @summary.day, format: "%-d %B" %></h2>
          <p class="whitespace-pre-line <%= "text-muted" unless @summary.written_by_ai? %>"><%= @summary.body %></p>
          <dl class="flex flex-wrap gap-x-6 gap-y-2 tabular-nums">
            <% figures.each do |label, value| %>
              <div><dt class="text-xs text-muted"><%= label %></dt><dd class="font-bold"><%= value %></dd></div>
            <% end %>
          </dl>
          <p class="text-xs text-muted">From yesterday 00:00 to today 08:00.<%= " Worded by AI." if @summary.written_by_ai? %></p>
        </section>
      <% end %>
    </div>
  ERB
end
