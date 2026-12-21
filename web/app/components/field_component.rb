# Label, input, hint and error for one form field.
class FieldComponent < ViewComponent::Base
  def initialize(form:, attribute:, label:, as: :text_field, hint: nil, choices: nil, **input)
    @form = form
    @attribute = attribute
    @label = label
    @as = as
    @hint = hint
    @choices = choices
    @input = input.merge(class: "input")
  end

  def error
    object = @form.object
    return unless object.respond_to?(:errors)

    # Rupee and kW fields are saved under a different column name.
    names = [ @attribute, @attribute.to_s.sub("_rupees", "_paise").to_sym, @attribute.to_s.sub("_kw", "_w").to_sym ]
    names.uniq.flat_map { |name| object.errors[name] }.first
  end

  def control
    return @form.select(@attribute, @choices, {}, @input) if @as == :select

    @form.public_send(@as, @attribute, **@input)
  end

  erb_template <<~ERB
    <div>
      <%= @form.label @attribute, @label, class: "mb-1 block font-semibold" %>
      <%= control %>
      <% if @hint %><p class="mt-1 text-xs text-muted"><%= @hint %></p><% end %>
      <% if error %><p class="mt-1 font-semibold text-bad" role="alert">⚠ <%= @label %> <%= error %></p><% end %>
    </div>
  ERB
end
