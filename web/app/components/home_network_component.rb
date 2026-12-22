# The live part of the Home screen. It is replaced as one piece when something changes.
class HomeNetworkComponent < ViewComponent::Base
  def initialize(snapshot)
    @snapshot = snapshot
  end

  def stats
    [
      [ "Charging now", "#{ChargerTileComponent.kw(@snapshot.total_power_w)} kW", pluralize(@snapshot.cars, "car") ],
      [ "Energy today", "#{number_with_precision(@snapshot.energy_today_wh / 1000.0, precision: 1, delimiter: ',')} kWh", pluralize(@snapshot.sessions_today, "session") ],
      [ "Chargers online", "#{@snapshot.online_count} of #{@snapshot.chargers.size}", pluralize(@snapshot.sites.size, "site") ]
    ]
  end

  erb_template <<~ERB
    <%# "contents" lets Home place its notifications between the map and the figures. %>
    <div id="network-live" class="contents">
      <div class="order-1"><%= render NetworkMapComponent.new(@snapshot) %></div>
      <div class="order-3 grid grid-cols-3 gap-2 sm:gap-4">
        <% stats.each do |label, value, note| %>
          <section class="card !p-3 sm:!p-4">
            <p class="text-muted"><%= label %></p>
            <p class="font-mono text-base font-bold tabular-nums sm:text-title"><%= value %></p>
            <p class="text-muted"><%= note %></p>
          </section>
        <% end %>
      </div>
      <% @snapshot.sites.each do |site| %>
        <% next if site.chargers.empty? %>
        <section class="order-4 flex flex-col gap-2">
          <h2 class="text-base font-bold"><%= link_to site.name, site %></h2>
          <div class="grid grid-cols-2 gap-3 sm:grid-cols-4">
            <% @snapshot.chargers_of(site).each do |charger| %>
              <%= render ChargerTileComponent.new(charger: charger, power_w: @snapshot.power_w(charger)) %>
            <% end %>
          </div>
        </section>
      <% end %>
    </div>
  ERB
end
