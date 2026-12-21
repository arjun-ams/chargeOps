module Gateway
  # Copies charger IDs and password hashes to Redis, where the gateway reads them.
  # The whole list is rewritten, so renamed and removed chargers drop out.
  class SyncChargers
    KEY = "ocpp:chargers"

    def self.call(redis: Redis.new(url: Rails.configuration.x.redis_url, timeout: 1))
      hashes = Charger.pluck(:identity, :password_digest).to_h
      redis.multi do |transaction|
        transaction.del(KEY)
        transaction.hset(KEY, hashes) if hashes.any?
      end
      true
    rescue Redis::BaseError => error
      # The change stays saved; the next save or start copies it.
      Rails.logger.warn("Charger logins not copied to Redis: #{error.message}")
      false
    ensure
      redis&.close
    end
  end
end
