# One line of the chat: the user's words, or Morbis's answer with its cards.
class MorbisMessageComponent < ViewComponent::Base
  # question: what was asked, for the Try again button.
  def initialize(message, question: nil)
    @message = message
    @question = question
  end

  def mine? = @message["role"] == "user"

  def give_up_at = (Time.iso8601(@message["at"]) + Morbis::History::STUCK_AFTER).iso8601

  erb_template <<~ERB
    <div id="message-<%= @message['id'] %>" class="<%= mine? ? 'ask-you' : 'ask-bot' %>">
      <% if mine? %>
        <p><%= @message["text"] %></p>
      <% else %>
        <p class="text-xs font-bold text-accent">Morbis</p>
        <% if @message["state"] == "working" && @message["text"].blank? %>
          <div data-controller="stale" data-stale-ends-value="<%= give_up_at %>">
            <p class="text-muted" role="status" data-stale-target="waiting"><%= @message["doing"] || "Thinking…" %></p>
            <div class="flex flex-col items-start gap-2" data-stale-target="lost" hidden>
              <p class="text-bad" role="alert"><span aria-hidden="true">⊘</span> No answer arrived.</p>
              <% if @question %><%= button_to "Try again", helpers.ask_path, params: { question: @question }, class: "btn", data: { turbo_submits_with: "Asking…" } %><% end %>
            </div>
          </div>
        <% elsif @message["state"] == "failed" %>
          <p class="text-bad" role="alert"><span aria-hidden="true">⊘</span> <%= @message["text"] %></p>
          <% if @question %><%= button_to "Try again", helpers.ask_path, params: { question: @question }, class: "btn", data: { turbo_submits_with: "Asking…" } %><% end %>
        <% else %>
          <div class="whitespace-pre-line"><%= @message["text"] %></div>
          <% if @message["doing"] %><p class="text-muted" role="status"><%= @message["doing"] %></p><% end %>
        <% end %>
        <% @message["cards"].to_a.each do |card| %>
          <section class="card overflow-x-auto">
            <h2 class="mb-2 text-base font-bold"><%= card["title"] %></h2>
            <table class="table tabular-nums">
              <thead><tr><% card["headers"].each do |header| %><th scope="col"><%= header %></th><% end %></tr></thead>
              <tbody><% card["rows"].each do |row| %><tr><% row.each do |cell| %><td><%= cell %></td><% end %></tr><% end %></tbody>
            </table>
            <% if card["more"].positive? %><p class="text-muted">and <%= card["more"] %> more</p><% end %>
            <p class="mt-2 text-muted">Source: <%= link_to card["source"], card["path"], class: "link" %></p>
          </section>
        <% end %>
      <% end %>
    </div>
  ERB
end
