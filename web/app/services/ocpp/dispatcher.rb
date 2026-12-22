module Ocpp
  # Saves what a message means and returns the reply frame, or nil when none is due.
  class Dispatcher
    HANDLERS = {
      "BootNotification" => Handlers::BootNotification,
      "Heartbeat" => Handlers::Heartbeat,
      "StatusNotification" => Handlers::StatusNotification,
      "Authorize" => Handlers::Authorize,
      "StartTransaction" => Handlers::StartTransaction,
      "MeterValues" => Handlers::MeterValues,
      "StopTransaction" => Handlers::StopTransaction,
      "SecurityEventNotification" => Handlers::SecurityEventNotification
    }.freeze

    # Messages that can change what a screen shows.
    VISIBLE = %w[ BootNotification StatusNotification StartTransaction MeterValues StopTransaction ].freeze

    RESULT = 3
    ERROR = 4

    # Yields the charger when the screens need redrawing.
    def self.call(message)
      charger = Charger.find_by(identity: message.charger)
      unless charger
        Rails.logger.warn("OCPP message from unknown charger #{message.charger}")
        return
      end

      # Any message from an offline charger brings it back online.
      visible = !message.call? || VISIBLE.include?(message.action) || !charger.online

      frame = case message.type
      when "connected" then Presence.connected(charger, message)
      when "disconnected" then Presence.disconnected(charger, message)
      when "call" then answer(charger, message)
      else Rails.logger.warn("Unknown OCPP entry type #{message.type} from #{charger.identity}")
      end
      yield charger if visible && block_given?
      frame
    end

    def self.answer(charger, message)
      Presence.seen(charger, message)
      handler = HANDLERS[message.action]
      return [ ERROR, message.message_id, "NotImplemented", "#{message.action} is not supported yet", {} ] unless handler

      [ RESULT, message.message_id, handler.call(charger, message) ]
    end
    private_class_method :answer
  end
end
