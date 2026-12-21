class CardComponent < ViewComponent::Base
  def initialize(title: nil)
    @title = title
  end

  erb_template <<~ERB
    <section class="card">
      <% if @title %><h2 class="mb-3 text-base font-bold"><%= @title %></h2><% end %>
      <%= content %>
    </section>
  ERB
end
