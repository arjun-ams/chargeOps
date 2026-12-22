# The command buttons. Sent only on the stream that admins and operators listen to.
class ChargerControlsComponent < ViewComponent::Base
  def initialize(details)
    @details = details
    @charger = details.charger
  end

  def self.stream(charger_id) = "charger_#{charger_id}_controls"

  def cards = @details.cards.map { |tag| [ "#{tag.customer.name} (#{tag.code})", tag.id ] }

  def startable?(connector) = Commands::Send::FREE.include?(connector.status) && !@details.active_session(connector)

  erb_template <<~ERB
    <div id="charger-controls">
      <%= render CardComponent.new(title: "Control") do %>
        <% if !@charger.online? %>
          <p class="text-muted">Commands can be sent when the charger is back online.</p>
        <% else %>
          <ul class="flex flex-col gap-3">
            <% @charger.connectors.each do |connector| %>
              <li class="flex flex-wrap items-center gap-2">
                <b class="mr-auto">Plug <%= connector.number %></b>
                <% if startable?(connector) && cards.any? %>
                  <%= render DialogComponent.new(button: "Start charging", title: "Start charging on plug \#{connector.number}?", id: "start-\#{connector.id}") do %>
                    <%= form_with url: charger_commands_path(@charger), class: "flex flex-col gap-3" do |form| %>
                      <%= form.hidden_field :kind, value: "remote_start", id: nil %>
                      <%= form.hidden_field :connector_id, value: connector.id, id: nil %>
                      <label class="block font-semibold">Customer's card
                        <%= select_tag :id_tag_id, options_for_select(cards), class: "input mt-1", id: nil %>
                      </label>
                      <%= form.submit "Start", class: "btn btn-primary", data: { turbo_submits_with: "Sending…" } %>
                    <% end %>
                  <% end %>
                <% end %>
                <% if @details.active_session(connector) %>
                  <%= render DialogComponent.new(button: "Stop charging", title: "Stop the charge on plug \#{connector.number}?", id: "stop-\#{connector.id}") do %>
                    <p class="mb-3">The car stops getting energy.</p>
                    <%= button_to "Stop charging", charger_commands_path(@charger), params: { kind: "remote_stop", connector_id: connector.id }, class: "btn btn-primary", form: { data: { turbo_submits_with: "Sending…" } } %>
                  <% end %>
                <% end %>
                <%= button_to "Unlock plug", charger_commands_path(@charger), params: { kind: "unlock_connector", connector_id: connector.id }, class: "btn", form: { data: { turbo_submits_with: "Sending…" } } %>
              </li>
            <% end %>
          </ul>
          <div class="mt-3 flex justify-end border-t border-line pt-3">
            <%= render DialogComponent.new(button: "Restart charger", title: "Restart \#{@charger.identity}?", id: "reset") do %>
              <%= form_with url: charger_commands_path(@charger), class: "flex flex-col gap-3" do |form| %>
                <%= form.hidden_field :kind, value: "reset", id: nil %>
                <p>Any charge in progress stops.</p>
                <label class="block font-semibold">How
                  <%= select_tag :reset_type, options_for_select([ [ "Soft: restart the software", "Soft" ], [ "Hard: switch off and on", "Hard" ] ]), class: "input mt-1", id: nil %>
                </label>
                <%= form.submit "Restart", class: "btn btn-primary", data: { turbo_submits_with: "Sending…" } %>
              <% end %>
            <% end %>
          </div>
        <% end %>
      <% end %>
    </div>
  ERB
end
