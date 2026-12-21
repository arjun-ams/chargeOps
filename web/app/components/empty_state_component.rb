# Never a blank table: say what is missing and offer the next step.
class EmptyStateComponent < ViewComponent::Base
  renders_one :action

  def initialize(title:, message:)
    @title = title
    @message = message
  end

  erb_template <<~ERB
    <section class="card flex flex-col items-center gap-2 py-12 text-center">
      <h2 class="text-base font-bold"><%= @title %></h2>
      <p class="text-muted"><%= @message %></p>
      <%= action %>
    </section>
  ERB
end
