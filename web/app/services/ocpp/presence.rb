module Ocpp
  # Online, offline and "last seen". Written straight to the columns: these are not user edits.
  # A diary row is added only when online really changes, so a repeat adds nothing.
  module Presence
    def self.connected(charger, message)
      ActiveRecord::Base.transaction do
        go_online(Charger.where(id: charger.id), charger, message, connection_id: message.connection_id)
        Charger.where(id: charger.id).update_all(connection_id: message.connection_id)
        touch(charger, message.received_at)
      end
      nil
    end

    # An older connection closing says nothing about the current one.
    def self.disconnected(charger, message)
      ActiveRecord::Base.transaction do
        changed = Charger.where(id: charger.id, connection_id: message.connection_id, online: true).update_all(online: false)
        record(charger, "offline", message.received_at) if changed.positive?
      end
      nil
    end

    def self.seen(charger, message)
      ActiveRecord::Base.transaction do
        go_online(Charger.where(id: charger.id, connection_id: message.connection_id), charger, message)
        touch(charger, message.received_at)
      end
    end

    def self.go_online(scope, charger, message, **changes)
      changed = scope.where(online: false).update_all(online: true, **changes)
      return if changed.zero?

      record(charger, "online", message.received_at)
      Alerts::Resolve.call(Alert.where(kind: "offline", charger_id: charger.id))
    end

    def self.record(charger, kind, time)
      ChargerEvent.create!(charger: charger, kind: kind, occurred_at: time)
    end

    # Never backwards, so working through an old queue cannot make a charger look fresher.
    def self.touch(charger, time)
      Charger.where(id: charger.id).where("last_seen_at IS NULL OR last_seen_at < ?", time).update_all(last_seen_at: time)
    end
    private_class_method :go_online, :record, :touch
  end
end
