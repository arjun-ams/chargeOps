# One charger on the Home screen.
class ChargerTileComponent < ViewComponent::Base
  def initialize(charger:, power_w:)
    @charger = charger
    @power_w = power_w
  end

  def self.kw(watts) = (watts / 1000.0).round

  erb_template <<~ERB
    <%= link_to @charger, id: "tile-\#{@charger.id}", class: "card flex min-h-24 flex-col justify-between gap-2 !p-3 hover:border-edge \#{'tile-fault' if @charger.display_status == 'Faulted'}" do %>
      <span class="flex items-center justify-between gap-2">
        <b><%= @charger.identity %></b>
        <% if @power_w.positive? %><span class="font-mono text-xs"><%= self.class.kw(@power_w) %> kW</span><% end %>
      </span>
      <span class="text-xs"><%= render StatusBadgeComponent.new(@charger.display_status) %></span>
      <% if @power_w.positive? %><span class="flow" aria-hidden="true"></span><% end %>
    <% end %>
  ERB
end
