# Short pop-up messages after an action.
class FlashComponent < ViewComponent::Base
  def initialize(flash)
    @messages = flash.to_hash.slice("notice", "alert")
  end

  def render?
    @messages.any?
  end

  erb_template <<~ERB
    <div class="fixed bottom-20 right-3 z-20 flex max-w-sm flex-col gap-2 md:bottom-4">
      <% @messages.each do |kind, text| %>
        <p class="card flex items-center gap-2 bg-surface! font-semibold <%= kind == "alert" ? "text-bad" : "text-ok" %>"
           role="<%= kind == "alert" ? "alert" : "status" %>" data-controller="toast">
          <span aria-hidden="true"><%= kind == "alert" ? "⚠" : "✓" %></span> <%= text %>
        </p>
      <% end %>
    </div>
  ERB
end
