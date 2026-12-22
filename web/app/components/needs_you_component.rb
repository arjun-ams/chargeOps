# Chargers that want attention: faults one by one, offline ones together.
class NeedsYouComponent < ViewComponent::Base
  NAMED = 4

  def initialize(faulted:, offline:)
    @faulted = faulted
    @offline = offline
  end

  def offline_names
    names = @offline.first(NAMED).map(&:identity).join(", ")
    @offline.size > NAMED ? "#{names} and #{@offline.size - NAMED} more" : names
  end

  erb_template <<~ERB
    <section class="card flex flex-col gap-3">
      <h2 class="text-base font-bold">Needs you</h2>
      <% if @faulted.empty? && @offline.empty? %>
        <p class="text-muted"><span class="text-ok" aria-hidden="true">✓</span> All chargers are online with no faults.</p>
      <% end %>
      <% @faulted.each do |charger| %>
        <div class="flex flex-wrap items-center justify-between gap-3">
          <div><%= render StatusBadgeComponent.new("Faulted") %><p><b><%= charger.identity %></b></p></div>
          <%= link_to "Open \#{charger.identity}", charger, class: "btn" %>
        </div>
      <% end %>
      <% if @offline.any? %>
        <div class="flex flex-wrap items-center justify-between gap-3">
          <div><%= render StatusBadgeComponent.new("Offline") %><p><b><%= pluralize(@offline.size, "charger") %> offline.</b> <%= offline_names %>.</p></div>
          <%= link_to "See chargers", chargers_path, class: "btn" %>
        </div>
      <% end %>
    </section>
  ERB
end
