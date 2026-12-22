# The AI's requests, waiting or just answered. Load charger, requested_by and command first.
class ApprovalCardsComponent < ViewComponent::Base
  def initialize(actions)
    @actions = actions
  end

  def title(action) = "#{action.payload['type']} restart of #{action.charger.identity}"

  def outcome(action)
    case action.current_status
    when "approved" then [ "✓", "text-ok", "Approved. The charger's answer is in its command list." ]
    when "declined" then [ "⊘", "text-bad", "Declined. Nothing was sent." ]
    else [ "○", "text-off", "Expired. Nothing was sent." ]
    end
  end

  def clock(action)
    seconds = [ (action.expires_at - Time.current).ceil, 0 ].max
    format("%d:%02d", seconds / 60, seconds % 60)
  end

  erb_template <<~ERB
    <div id="approval-cards" class="flex flex-col gap-3 <%= "hidden" if @actions.empty? %>">
      <% @actions.each do |action| %>
        <section class="card flex flex-col gap-2" aria-label="<%= title(action) %>" <%= "data-answered" unless action.current_status == "pending" %>>
          <h2 class="text-base font-bold"><%= title(action) %></h2>
          <p class="text-muted">Asked by <%= action.requested_by.name %>'s AI · Reason: <%= action.reason %></p>
          <% if action.current_status == "pending" %>
            <div class="flex flex-col gap-2" data-controller="countdown" data-countdown-ends-value="<%= action.expires_at.iso8601 %>">
              <p class="font-semibold text-warn" role="status"><span aria-hidden="true">◔</span> Waiting for your approval · <span data-countdown-target="clock" class="tabular-nums">Expires in <%= clock(action) %></span></p>
              <div class="flex flex-wrap gap-2" data-countdown-target="buttons">
                <%= button_to "Approve restart", helpers.pending_action_approval_path(action), class: "btn btn-primary", form: { data: { turbo_submits_with: "Approving…" } } %>
                <%= button_to "Decline", helpers.pending_action_decline_path(action), class: "btn", form: { data: { turbo_submits_with: "Declining…" } } %>
              </div>
            </div>
          <% else %>
            <% icon, colour, words = outcome(action) %>
            <p class="font-semibold <%= colour %>"><span aria-hidden="true"><%= icon %></span> <%= words %></p>
          <% end %>
        </section>
      <% end %>
    </div>
  ERB
end
