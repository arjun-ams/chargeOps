# The number on the bell. Nothing is shown when everything has been read.
class BellCountComponent < ViewComponent::Base
  def initialize(count)
    @count = count
  end

  erb_template <<~ERB
    <span id="bell-count" class="bell-count <%= "invisible" if @count.zero? %>"><%= @count > 99 ? "99+" : @count %><span class="sr-only"> unread</span></span>
  ERB
end
