module Network
  # Sends the changed screens to open browsers. Never allowed to hold up or fail a charger's message.
  class Broadcast
    HOME = "network"

    def self.charger_stream(charger_id) = "charger_#{charger_id}"
    def self.session_stream(session_id) = "session_#{session_id}"

    def self.call(*charger_ids)
      Rails.application.executor.wrap do
        push(HOME, "network-live", HomeNetworkComponent.new(Snapshot.load))
        charger_ids.each do |id|
          details = ChargerDetails.load(id)
          push(charger_stream(id), "charger-live", ChargerLiveComponent.new(details))
          push(ChargerControlsComponent.stream(id), "charger-controls", ChargerControlsComponent.new(details))
          sessions(id)
        end
      end
    rescue StandardError => error
      Rails.logger.error("Live update for charger IDs #{charger_ids.inspect} failed: #{error.class}: #{error.message}")
    end

    # Running charges, and those that changed a moment ago, such as one just stopped.
    def self.sessions(charger_id)
      mine = ChargingSession.where(connector_id: Connector.where(charger_id: charger_id).select(:id))
      mine.where(status: "active").or(mine.where(updated_at: 2.minutes.ago..)).ids.each do |id|
        details = ChargingSessions::Details.load(id)
        push(session_stream(id), "session-live", SessionLiveComponent.new(details))
        push(SessionControlsComponent.stream(id), "session-controls", SessionControlsComponent.new(details))
      end
    end

    def self.push(stream, target, component)
      html = ApplicationController.render(component, layout: false)
      # Morphing changes only what differs, so animations carry on.
      Turbo::StreamsChannel.broadcast_replace_to(stream, target: target, html: html, attributes: { method: :morph })
    end
    private_class_method :push, :sessions
  end
end
