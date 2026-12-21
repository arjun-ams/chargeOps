module Ocpp
  # Online, offline and "last seen". Written straight to the columns: these are not user edits.
  module Presence
    def self.connected(charger, message)
      Charger.where(id: charger.id).update_all(online: true, connection_id: message.connection_id)
      touch(charger, message.received_at)
      nil
    end

    # An older connection closing says nothing about the current one.
    def self.disconnected(charger, message)
      Charger.where(id: charger.id, connection_id: message.connection_id).update_all(online: false)
      nil
    end

    def self.seen(charger, message)
      Charger.where(id: charger.id, connection_id: message.connection_id).update_all(online: true)
      touch(charger, message.received_at)
    end

    # Never backwards, so working through an old queue cannot make a charger look fresher.
    def self.touch(charger, time)
      Charger.where(id: charger.id).where("last_seen_at IS NULL OR last_seen_at < ?", time).update_all(last_seen_at: time)
    end
    private_class_method :touch
  end
end
