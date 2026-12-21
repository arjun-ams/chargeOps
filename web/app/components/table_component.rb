# Pass the rows as the block; wide tables scroll sideways on a phone.
class TableComponent < ViewComponent::Base
  def initialize(headers:)
    @headers = headers
  end

  erb_template <<~ERB
    <div class="card overflow-x-auto">
      <table class="table tabular-nums">
        <thead><tr><% @headers.each do |header| %><th scope="col"><%= header %></th><% end %></tr></thead>
        <tbody><%= content %></tbody>
      </table>
    </div>
  ERB
end
