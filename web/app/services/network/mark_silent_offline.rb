module Network
  # A connection can look open while nothing arrives, such as after a gateway crash.
  class MarkSilentOffline
    # Two missed heartbeats.
    SILENCE = 40.seconds

    def self.call
      silent = Charger.where(online: true).where("last_seen_at IS NULL OR last_seen_at < ?", SILENCE.ago)
      silent.find_each do |charger|
        ActiveRecord::Base.transaction do
          # Asked again, in case a message arrived meanwhile.
          next if silent.where(id: charger.id).update_all(online: false).zero?

          ChargerEvent.create!(charger: charger, kind: "offline", occurred_at: Time.current)
          # It has already been quiet long enough, so no further wait.
          Alerts::Open.call(kind: "offline", charger: charger)
          Rails.logger.warn("#{charger.identity} marked offline after #{SILENCE.to_i} seconds of silence")
        end
      end
    end
  end
end
