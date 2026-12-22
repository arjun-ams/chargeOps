# Sends each person their own bell and lists, because unread and buttons differ.
class BroadcastAlertsJob < ApplicationJob
  def perform
    User.find_each do |user|
      inbox = Alerts::Inbox.new(user)
      latest = inbox.latest(100)

      push(user, "bell-count", BellCountComponent.new(inbox.unread_count))
      { "bell-list" => [ 8, false ], "home-notifications" => [ 5, true ], "alerts-list" => [ 100, true ] }.each do |id, (limit, actions)|
        push(user, id, AlertListComponent.new(id: id, alerts: latest.first(limit), user: user, actions: actions))
      end
    end
  end

  private

  def push(user, target, component)
    html = ApplicationController.render(component, layout: false)
    Turbo::StreamsChannel.broadcast_replace_to("notifications_#{user.id}", target: target, html: html, attributes: { method: :morph })
  end
end
