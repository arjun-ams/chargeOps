# The live part of a session's page.
class SessionLiveComponent < ViewComponent::Base
  def initialize(details)
    @details = details
    @session = details.session
    @amount = details.amount
  end

  def energy = number_with_precision(@amount.energy_wh / 1000.0, precision: 2)
  def flowing? = @details.power_w.positive?

  def state
    return [ "⊘", "text-bad", "Refused" ] if @session.status == "rejected"
    return [ "✓", "text-ok", "Finished" ] unless @details.active?
    return [ "⚡", "text-accent", "Charging" ] if flowing?

    [ "◔", "text-warn", "Not getting energy just now" ]
  end

  def note
    return "Needs a check: #{review_explained}" if @session.awaiting_review?
    return unless @details.active? && !flowing? && @details.last_reading_at

    "Last reading at #{l @details.last_reading_at, format: :short}."
  end

  def review_explained
    case @session.review_reason
    when "missing_stop" then "the charger never said this charge ended, so it was closed at the last reading."
    when "meter_went_backwards" then "the last meter reading was lower than the first."
    else @session.review_label
    end
  end

  def checked
    return unless @session.reviewed_at

    "Checked by #{@session.reviewed_by.name} on #{l @session.reviewed_at, format: :short}. Was: #{@session.review_label.downcase}."
  end

  def price = "#{helpers.rupees(@session.rate_paise_per_kwh)}/kWh + #{helpers.rupees(@session.session_fee_paise)} fee"

  def kwh(wh) = number_with_precision(wh / 1000.0, precision: 2)

  def no_bill
    return if @details.active? || @details.bill

    @session.status == "rejected" ? "The card was refused, so there is nothing to pay." : "No bill yet: this charge needs a check."
  end

  erb_template <<~ERB
    <div id="session-live" class="flex flex-col gap-4">
      <section class="card flex flex-col items-center gap-4 text-center">
        <p class="font-semibold <%= state[1] %>" role="status"><span aria-hidden="true"><%= state[0] %></span> <%= state[2] %></p>
        <div class="reactor">
          <svg viewBox="0 0 340 340" aria-hidden="true">
            <circle class="reactor-core" cx="170" cy="170" r="126" />
            <% if flowing? %>
              <circle class="reactor-ring" cx="170" cy="170" r="144" />
              <circle class="reactor-ticks" cx="170" cy="170" r="162" />
            <% end %>
          </svg>
          <p><span class="block font-mono text-5xl font-bold tabular-nums"><%= energy %></span><span class="text-muted">kWh delivered</span></p>
        </div>
        <div class="grid w-full grid-cols-2 gap-4">
          <div>
            <p class="text-muted"><%= @details.active? ? "Cost so far" : "Amount" %></p>
            <p class="font-mono text-title font-bold tabular-nums"><%= helpers.rupees(@amount.total_paise) %></p>
            <p class="text-xs text-muted"><%= price %></p>
          </div>
          <div>
            <p class="text-muted">Power now</p>
            <p class="font-mono text-title font-bold tabular-nums text-accent"><%= ChargerTileComponent.kw(@details.power_w) %> kW</p>
            <p class="text-xs text-muted"><%= pluralize(@details.minutes, "minute") %></p>
          </div>
        </div>
        <% if flowing? %><span class="flow w-full" aria-hidden="true"></span><% end %>
        <% if note %><p class="text-warn"><%= note %></p><% end %>
        <% if checked %><p class="text-ok"><span aria-hidden="true">✓</span> <%= checked %></p><% end %>
        <% if @details.stop_command %><p>Stop charging: <%= render CommandStateComponent.new(@details.stop_command) %></p><% end %>
      </section>

      <% if (bill = @details.bill) %>
        <%= render CardComponent.new(title: "Bill") do %>
          <dl class="grid grid-cols-[1fr_auto] gap-y-2 tabular-nums">
            <dt>Energy: <%= kwh(bill.energy_wh) %> kWh at <%= helpers.rupees(bill.rate_paise_per_kwh) %></dt><dd class="text-right"><%= helpers.rupees(bill.energy_paise) %></dd>
            <dt>Session fee</dt><dd class="text-right"><%= helpers.rupees(bill.fee_paise) %></dd>
            <dt class="border-t border-line pt-2 font-semibold">Total</dt><dd class="border-t border-line pt-2 text-right font-semibold"><%= helpers.rupees(bill.total_paise) %></dd>
          </dl>
        <% end %>
      <% elsif no_bill %>
        <p class="card text-muted"><%= no_bill %></p>
      <% end %>

      <%= render CardComponent.new(title: "Energy delivered (kWh)") do %>
        <%= render EnergyGraphComponent.new(points: @details.points) %>
      <% end %>
    </div>
  ERB
end
