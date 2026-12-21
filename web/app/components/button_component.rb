# A link or a button that looks like one.
class ButtonComponent < ViewComponent::Base
  def initialize(label, href: nil, primary: false, **html)
    @label = label
    @href = href
    @html = html
    @html[:class] = [ "btn", ("btn-primary" if primary), html[:class] ].compact.join(" ")
  end

  def call
    return link_to(@label, @href, **@html) if @href

    tag.button(@label, type: "button", **@html)
  end
end
