# A button that opens a box asking the person to confirm.
class DialogComponent < ViewComponent::Base
  def initialize(button:, title:)
    @button = button
    @title = title
  end

  erb_template <<~ERB
    <div data-controller="dialog">
      <button type="button" class="btn" data-action="dialog#open"><%= @button %></button>
      <dialog class="card m-auto max-w-sm bg-surface! text-left text-text" data-dialog-target="box">
        <h2 class="mb-2 text-base font-bold"><%= @title %></h2>
        <%= content %>
        <button type="button" class="btn mt-2" data-action="dialog#close">Cancel</button>
      </dialog>
    </div>
  ERB
end
