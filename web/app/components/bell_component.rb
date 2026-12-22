# The bell at the top right, with the latest messages under it.
class BellComponent < ViewComponent::Base
  def initialize(count:, alerts:, user:)
    @count = count
    @alerts = alerts
    @user = user
  end

  erb_template <<~ERB
    <details class="relative" data-controller="bell" data-bell-url-value="<%= alert_reads_path %>" data-action="toggle->bell#opened click@window->bell#outside keydown.esc@window->bell#close">
      <summary class="btn relative list-none !px-3" aria-label="Notifications" title="Notifications">
        <%= helpers.icon :bell %>
        <%= render BellCountComponent.new(@count) %>
      </summary>
      <div class="bell-panel">
        <h2 class="mb-2 text-base font-bold">Notifications</h2>
        <%= render AlertListComponent.new(id: "bell-list", alerts: @alerts, user: @user, actions: false) %>
        <%= link_to "See all", alerts_path, class: "link mt-3 inline-block" %>
      </div>
    </details>
  ERB
end
