# The Stop button. Sent only on the stream that admins and operators listen to.
class SessionControlsComponent < ViewComponent::Base
  def initialize(details)
    @details = details
    @session = details.session
    @charger = details.charger
  end

  def self.stream(session_id) = "session_#{session_id}_controls"

  def stoppable? = @details.active? && @charger.online?

  erb_template <<~ERB
    <div id="session-controls" class="flex justify-end <%= "hidden" unless stoppable? %>">
      <% if stoppable? %>
        <%= render DialogComponent.new(button: "Stop charging", title: "Stop this charge?", id: "session-stop") do %>
          <p class="mb-3">The car stops getting energy.</p>
          <%= button_to "Stop charging", helpers.charger_commands_path(@charger), params: { kind: "remote_stop", connector_id: @session.connector_id }, class: "btn btn-primary", form: { data: { turbo_submits_with: "Sending…" } } %>
        <% end %>
      <% end %>
    </div>
  ERB
end
