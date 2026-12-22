# The energy network: a core, a hub for each site and a node for each charger.
# A line moves only while power is really flowing along it.
class NetworkMapComponent < ViewComponent::Base
  CORE = [ 500, 250 ].freeze
  SYMBOLS = {
    "Available" => [ "text-ok", "✓" ], "Preparing" => [ "text-warn", "…" ], "Charging" => [ "text-accent", "⚡" ],
    "SuspendedEV" => [ "text-warn", "❚❚" ], "SuspendedEVSE" => [ "text-warn", "❚❚" ], "Finishing" => [ "text-warn", "…" ],
    "Reserved" => [ "text-warn", "◆" ], "Unavailable" => [ "text-off", "⊘" ], "Faulted" => [ "text-bad", "!" ],
    "Offline" => [ "text-off", "×" ]
  }.freeze

  Node = Data.define(:charger, :x, :y, :power_w)
  Hub = Data.define(:name, :x, :y, :nodes) do
    def flowing? = nodes.any? { |node| node.power_w.positive? }
  end

  def initialize(snapshot)
    @snapshot = snapshot
  end

  def hubs
    sites = @snapshot.sites.select { |site| site.chargers.any? }
    sites.each_with_index.map do |site, index|
      x, y = place(CORE, 330, 210, angle(index, sites.size))
      chargers = @snapshot.chargers_of(site)
      nodes = chargers.each_with_index.map do |charger, number|
        node_x, node_y = place([ x, y ], 92, 92, (number * 360.0 / chargers.size) - 70)
        Node.new(charger:, x: node_x, y: node_y, power_w: @snapshot.power_w(charger))
      end
      Hub.new(name: site.name, x:, y:, nodes:)
    end
  end

  # Fits the drawing, however many sites there are, with room for names.
  def view_box(all)
    points = [ CORE ] + all.flat_map { |hub| [ [ hub.x, hub.y ] ] + hub.nodes.map { |node| [ node.x, node.y ] } }
    xs, ys = points.transpose
    left = [ xs.min - 60, 0 ].min
    right = [ xs.max + 60, 1000 ].max
    top = ys.min - 40
    bottom = [ ys.max + 50, CORE[1] + 90 ].max
    "#{left} #{top} #{right - left} #{bottom - top}"
  end

  def total_kw = ChargerTileComponent.kw(@snapshot.total_power_w)

  private

  # Degrees, clockwise from the right. Three sites sit left, right and below the core.
  def angle(index, count)
    return [ 180, 0, 90 ][index] if count == 3

    180 + (index * 360.0 / count)
  end

  def place(centre, radius_x, radius_y, degrees)
    radians = degrees * Math::PI / 180
    [ (centre[0] + radius_x * Math.cos(radians)).round, (centre[1] + radius_y * Math.sin(radians)).round ]
  end

  erb_template <<~ERB
    <section class="card map">
      <h2 class="mb-2 text-base font-bold">Energy network</h2>
      <% all = hubs %>
      <svg viewBox="<%= view_box(all) %>" role="group" aria-label="Live map of chargers by site. The same chargers are listed below.">
        <% all.each do |hub| %>
          <path class="map-link <%= 'on' if hub.flowing? %>" d="M<%= hub.x %>,<%= hub.y %>L500,250" />
          <% hub.nodes.each do |node| %>
            <path class="map-link <%= 'on' if node.power_w.positive? %>" d="M<%= node.x %>,<%= node.y %>L<%= hub.x %>,<%= hub.y %>" />
          <% end %>
        <% end %>
        <% all.each do |hub| %>
          <circle class="map-hub" cx="<%= hub.x %>" cy="<%= hub.y %>" r="9" />
          <text class="map-site" x="<%= hub.x %>" y="<%= hub.y - 18 %>" text-anchor="middle"><%= hub.name %></text>
          <% hub.nodes.each do |node| %>
            <% status = node.charger.display_status %>
            <% colour, symbol = SYMBOLS.fetch(status) %>
            <a href="<%= charger_path(node.charger) %>" id="node-<%= node.charger.id %>" class="<%= colour %>" aria-label="<%= node.charger.identity %>, <%= StatusBadgeComponent::BADGES.fetch(status).first %>">
              <title><%= node.charger.identity %>: <%= StatusBadgeComponent::BADGES.fetch(status).first %></title>
              <% if status == "Faulted" %><circle class="map-pulse" cx="<%= node.x %>" cy="<%= node.y %>" r="17" /><% end %>
              <circle class="map-node" cx="<%= node.x %>" cy="<%= node.y %>" r="17" />
              <text class="map-symbol" x="<%= node.x %>" y="<%= node.y + 5 %>" text-anchor="middle"><%= symbol %></text>
              <text class="map-name" x="<%= node.x %>" y="<%= node.y + 32 %>" text-anchor="middle"><%= node.charger.identity %></text>
            </a>
          <% end %>
        <% end %>
        <circle class="map-core" cx="500" cy="250" r="66" />
        <text class="map-total" x="500" y="256" text-anchor="middle"><%= total_kw %></text>
        <text x="500" y="280" text-anchor="middle">kW FLOWING</text>
      </svg>
    </section>
  ERB
end
