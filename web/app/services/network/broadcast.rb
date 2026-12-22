module Network
  # Sends the changed screens to open browsers. Never allowed to hold up or fail a charger's message.
  class Broadcast
    HOME = "network"

    def self.charger_stream(charger_id) = "charger_#{charger_id}"

    def self.call(*charger_ids)
      Rails.application.executor.wrap do
        push(HOME, "network-live", HomeNetworkComponent.new(Snapshot.load))
        charger_ids.each do |id|
          details = ChargerDetails.load(id)
          push(charger_stream(id), "charger-live", ChargerLiveComponent.new(details))
          push(ChargerControlsComponent.stream(id), "charger-controls", ChargerControlsComponent.new(details))
        end
      end
    rescue StandardError => error
      Rails.logger.error("Live update for charger IDs #{charger_ids.inspect} failed: #{error.class}: #{error.message}")
    end

    def self.push(stream, target, component)
      html = ApplicationController.render(component, layout: false)
      # Morphing changes only what differs, so animations carry on.
      Turbo::StreamsChannel.broadcast_replace_to(stream, target: target, html: html, attributes: { method: :morph })
    end
    private_class_method :push
  end
end
