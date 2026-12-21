# The page title and its one main button.
class PageHeaderComponent < ViewComponent::Base
  renders_one :action

  def initialize(title:, subtitle: nil)
    @title = title
    @subtitle = subtitle
  end

  erb_template <<~ERB
    <header class="flex flex-wrap items-center justify-between gap-3">
      <div>
        <h1 class="text-title font-bold"><%= @title %></h1>
        <% if @subtitle %><p class="text-muted"><%= @subtitle %></p><% end %>
      </div>
      <%= action %>
    </header>
  ERB
end
