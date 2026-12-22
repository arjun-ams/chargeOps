# Energy delivered over time, drawn from the saved readings.
class EnergyGraphComponent < ViewComponent::Base
  def initialize(points:)
    @points = points
  end

  def top = [ @points.map(&:energy_wh).max, 1000 ].max
  def span = [ @points.last.time - @points.first.time, 1 ].max

  # Positions as percentages, so the drawing can stretch and the text stays readable.
  def x(point) = ((point.time - @points.first.time) * 100 / span).round(2)
  def y(point) = (100 - point.energy_wh * 100.0 / top).round(2)

  def kwh(wh) = number_with_precision(wh / 1000.0, precision: 2)
  def clock(time) = l(time, format: "%H:%M:%S")

  def line = @points.map { |point| "#{x(point)},#{y(point)}" }.join(" ")
  def readout = @points.map { |point| [ x(point), y(point), "#{clock(point.time)} · #{kwh(point.energy_wh)} kWh" ] }

  erb_template <<~ERB
    <div>
      <% if @points.size < 2 %>
        <p class="text-muted">The graph appears with the first reading.</p>
      <% else %>
        <div class="flex gap-2">
          <div class="flex flex-col justify-between text-xs text-muted" aria-hidden="true"><span><%= kwh(top) %></span><span>0</span></div>
          <div class="graph" data-controller="graph" data-graph-points-value="<%= readout.to_json %>" data-action="pointermove->graph#move pointerleave->graph#leave">
            <svg viewBox="0 0 100 100" preserveAspectRatio="none" role="img" aria-label="Energy rising to <%= kwh(@points.last.energy_wh) %> kWh. The table below has each reading.">
              <polygon class="graph-fill" points="0,100 <%= line %> <%= x(@points.last) %>,100" />
              <polyline class="graph-line" points="<%= line %>" />
            </svg>
            <span class="graph-cross" data-graph-target="cross" hidden></span>
            <span class="graph-dot" data-graph-target="dot" hidden></span>
            <span class="graph-tip" data-graph-target="tip" hidden></span>
          </div>
        </div>
        <div class="flex justify-between pl-8 text-xs text-muted" aria-hidden="true"><span><%= clock(@points.first.time) %></span><span><%= clock(@points.last.time) %></span></div>
        <details class="mt-3" data-controller="keep-open" data-action="turbo:before-morph-attribute->keep-open#keep">
          <summary class="cursor-pointer text-muted">Show as a table</summary>
          <div class="max-h-64 overflow-y-auto">
            <table class="table">
              <tr><th>Time</th><th>kWh</th></tr>
              <% @points.each do |point| %><tr><td><%= clock(point.time) %></td><td><%= kwh(point.energy_wh) %></td></tr><% end %>
            </table>
          </div>
        </details>
      <% end %>
    </div>
  ERB
end
