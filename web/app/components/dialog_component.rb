# A button that opens a box asking the person to confirm.
class DialogComponent < ViewComponent::Base
  # An id keeps the box in place when a live update redraws the page around it.
  def initialize(button:, title:, id: nil)
    @button = button
    @title = title
    @id = id
  end

  erb_template <<~ERB
    <div data-controller="dialog" id="<%= "dialog-\#{@id}" if @id %>" data-action="turbo:before-morph-element->dialog#keep">
      <button type="button" class="btn" data-action="dialog#open"><%= @button %></button>
      <dialog class="card m-auto max-w-sm bg-surface! text-left text-text" data-dialog-target="box">
        <h2 class="mb-2 text-base font-bold"><%= @title %></h2>
        <%= content %>
        <button type="button" class="btn mt-2" data-action="dialog#close">Cancel</button>
      </dialog>
    </div>
  ERB
end
