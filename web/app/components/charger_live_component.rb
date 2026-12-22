# The live part of a charger's page: status, plugs, machine, diary and recent sessions.
class ChargerLiveComponent < ViewComponent::Base
  def initialize(details)
    @details = details
    @charger = details.charger
  end

  def kwh(session) = "#{number_with_precision((session.latest_wh - session.start_wh) / 1000.0, precision: 2)} kWh"

  def event_text(event)
    plug = event.connector ? "Plug #{event.connector.number}" : "Charger"
    { "online" => "Came online", "offline" => "Went offline", "boot" => "Restarted" }.fetch(event.kind, plug)
  end

  COMMAND_STATES = {
    "sending" => [ "Sending", "text-warn", "◔" ], "accepted" => [ "Accepted", "text-ok", "✓" ],
    "rejected" => [ "Rejected", "text-bad", "⊘" ], "timed_out" => [ "Timed out", "text-off", "○" ]
  }.freeze

  def command_state(command)
    word, colour, icon = COMMAND_STATES.fetch(command.status)
    # Say what the charger said when it differs, such as "NotSupported".
    word = "#{word} (#{command.charger_answer})" if command.status == "rejected" && command.charger_answer != "Rejected"
    tag.span(class: "font-semibold #{colour}") { tag.span(icon, "aria-hidden": true) + " " + word }
  end

  def machine
    [ [ "Vendor", @charger.vendor ], [ "Model", @charger.model ], [ "Serial", @charger.serial_number ], [ "Firmware", @charger.firmware_version ] ]
      .select { |_, value| value.present? }
  end

  erb_template <<~ERB
    <div id="charger-live" class="flex flex-col gap-4">
      <%= render CardComponent.new(title: "Now") do %>
        <%= render StatusBadgeComponent.new(@charger.display_status) %>
        <p class="mt-1 text-muted">
          <%= @charger.last_seen_at ? "Last seen \#{l @charger.last_seen_at, format: :short}" : "Has never connected." %>
        </p>
      <% end %>

      <%= render CardComponent.new(title: "Plugs") do %>
        <ul class="flex flex-col gap-4">
          <% @charger.connectors.each do |connector| %>
            <% session = @details.active_session(connector) %>
            <% power = @details.power_w(connector) %>
            <li class="flex flex-col gap-1">
              <div class="flex flex-wrap items-center justify-between gap-2">
                <b>Plug <%= connector.number %></b>
                <%= render StatusBadgeComponent.new(@charger.online? ? connector.status : "Offline") %>
              </div>
              <% if session %>
                <p class="tabular-nums text-muted">This charge: <%= kwh(session) %><%= " at \#{ChargerTileComponent.kw(power)} kW" if power.positive? %></p>
              <% end %>
              <% if power.positive? %><span class="flow" aria-hidden="true"></span><% end %>
            </li>
          <% end %>
        </ul>
      <% end %>

      <% if @details.commands.any? %>
        <%= render TableComponent.new(headers: [ "Sent", "Command", "Answer", "By" ]) do %>
          <% @details.commands.each do |command| %>
            <tr>
              <td><%= l command.created_at, format: :short %></td>
              <td><%= command.label %><%= ", plug \#{command.connector.number}" if command.connector %></td>
              <td role="status"><%= command_state(command) %></td>
              <td><%= command.requested_by.name %></td>
            </tr>
          <% end %>
        <% end %>
      <% end %>

      <% if machine.any? %>
        <%= render CardComponent.new(title: "Machine") do %>
          <dl class="grid grid-cols-2 gap-x-4 gap-y-1 sm:grid-cols-4">
            <% machine.each do |label, value| %>
              <div><dt class="text-muted"><%= label %></dt><dd><%= value %></dd></div>
            <% end %>
          </dl>
        <% end %>
      <% end %>

      <% if @details.events.any? %>
        <%= render TableComponent.new(headers: [ "When", "What happened", "Status", "Code" ]) do %>
          <% @details.events.each do |event| %>
            <tr>
              <td><%= l event.occurred_at, format: :short %></td>
              <td><%= event_text(event) %></td>
              <td><% if event.status %><%= render StatusBadgeComponent.new(event.status) %><% end %></td>
              <td><%= event.error_code %></td>
            </tr>
          <% end %>
        <% end %>
      <% end %>

      <% if @details.sessions.any? %>
        <%= render TableComponent.new(headers: [ "Started", "Customer", "Plug", "Energy", "State" ]) do %>
          <% @details.sessions.each do |session| %>
            <tr>
              <td><%= l session.started_at, format: :short %></td>
              <td><%= session.customer&.name || "Unknown card" %></td>
              <td><%= session.connector.number %></td>
              <td><%= kwh(session) %></td>
              <td><%= { "active" => "Charging", "completed" => "Finished", "rejected" => "Refused" }.fetch(session.status) %><%= ", needs a check" if session.review_reason %></td>
            </tr>
          <% end %>
        <% end %>
      <% else %>
        <%= render CardComponent.new(title: "Recent sessions") do %>
          <p class="text-muted">No charging yet. Sessions appear here as soon as a car starts.</p>
        <% end %>
      <% end %>
    </div>
  ERB
end
