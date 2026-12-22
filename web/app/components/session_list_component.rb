# Rows of sessions; on a phone each one becomes a small card.
class SessionListComponent < ViewComponent::Base
  STATES = {
    "active" => [ "⚡", "text-accent", "Charging" ], "completed" => [ "✓", "text-ok", "Finished" ],
    "rejected" => [ "⊘", "text-bad", "Refused" ]
  }.freeze

  # older: the address of the next page, or nil.
  def initialize(sessions:, older: nil)
    @sessions = sessions
    @older = older
  end

  def energy(session)
    "#{number_with_precision(Billing::Amount.for(session).energy_wh / 1000.0, precision: 2)} kWh"
  end

  # The saved bill only: a running charge has no amount yet.
  def amount(session) = session.bill ? helpers.rupees(session.bill.total_paise) : "—"

  erb_template <<~ERB
    <div class="card">
      <table class="table table-cards tabular-nums">
        <thead><tr><th scope="col">Started</th><th scope="col">Customer</th><th scope="col">Charger and plug</th><th scope="col">Energy</th><th scope="col">Amount</th><th scope="col">State</th></tr></thead>
        <tbody>
          <% @sessions.each do |session| %>
            <% icon, colour, word = STATES.fetch(session.status) %>
            <tr>
              <td data-label="Started"><%= link_to l(session.started_at, format: :short), helpers.charging_session_path(session), class: "link" %></td>
              <td data-label="Customer"><%= session.customer&.name || "Unknown card" %></td>
              <td data-label="Charger and plug"><%= session.connector.charger.identity %>, plug <%= session.connector.number %></td>
              <td data-label="Energy"><%= energy(session) %></td>
              <td data-label="Amount"><%= amount(session) %></td>
              <td data-label="State">
                <div>
                  <span class="font-semibold <%= colour %>"><span aria-hidden="true"><%= icon %></span> <%= word %></span>
                  <% if session.awaiting_review? %><span class="block text-xs text-warn">Check: <%= session.review_label.downcase %></span><% end %>
                </div>
              </td>
            </tr>
          <% end %>
        </tbody>
      </table>
    </div>
    <% if @older %><div><%= render ButtonComponent.new("Older sessions", href: @older) %></div><% end %>
  ERB
end
