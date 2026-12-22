# Alerts, newest first. Used by the bell, Home and the Notifications page.
class AlertListComponent < ViewComponent::Base
  KINDS = {
    "offline" => [ "Offline", "text-off", "○" ], "fault" => [ "Fault", "text-bad", "⚠" ],
    "stuck_session" => [ "Stuck charge", "text-warn", "◔" ], "consumer_behind" => [ "App delay", "text-warn", "◔" ]
  }.freeze

  def initialize(id:, alerts:, user:, actions:)
    @id = id
    @alerts = alerts
    @user = user
    @actions = actions
  end

  def unread?(alert) = @user.alerts_seen_at.nil? || alert.opened_at > @user.alerts_seen_at

  def can_acknowledge?(alert) = @actions && alert.acknowledged_at.nil? && alert.resolved_at.nil? && AlertPolicy.new(@user, alert).acknowledge?

  def state(alert)
    [
      "Opened #{l alert.opened_at, format: :short}",
      ("Acknowledged by #{alert.acknowledged_by.name}" if alert.acknowledged_by),
      ("Resolved #{l alert.resolved_at, format: :short}" if alert.resolved_at)
    ].compact.join(" · ")
  end

  def can_explain?(alert) = @actions && AlertPolicy.new(@user, alert).explain?

  erb_template <<~ERB
    <ul id="<%= @id %>" class="flex flex-col divide-y divide-line">
      <% if @alerts.empty? %>
        <li class="text-muted"><span class="text-ok" aria-hidden="true">✓</span> Nothing to report. New problems appear here.</li>
      <% end %>
      <% @alerts.each do |alert| %>
        <% word, colour, icon = KINDS.fetch(alert.kind) %>
        <li id="<%= @id %>-<%= alert.id %>" class="flex flex-wrap items-center justify-between gap-2 py-3 first:pt-0 last:pb-0">
          <div class="min-w-0 flex-1">
            <p class="flex flex-wrap items-center gap-2 font-semibold <%= colour %>">
              <span><span aria-hidden="true"><%= icon %></span> <%= word %></span>
              <% if unread?(alert) %><span class="new-mark">New</span><% end %>
            </p>
            <p><%= alert.charger ? link_to(alert.title, alert.charger, class: "font-bold hover:underline") : tag.b(alert.title) %></p>
            <p class="text-muted"><%= alert.detail %></p>
            <p class="text-xs text-muted"><%= state(alert) %></p>
          </div>
          <% if can_acknowledge?(alert) || can_explain?(alert) %>
            <div class="flex flex-wrap gap-2">
              <% if can_acknowledge?(alert) %>
                <%= button_to "Acknowledge", alert_acknowledgement_path(alert), class: "btn", form: { data: { turbo_submits_with: "Saving…" } } %>
              <% end %>
              <% if can_explain?(alert) %>
                <%= button_to "Explain this", alert_explanation_path(alert), class: "btn", form: { data: { turbo_submits_with: "Asking…" } } %>
              <% end %>
            </div>
          <% end %>
        </li>
      <% end %>
    </ul>
  ERB
end
