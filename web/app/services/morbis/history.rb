module Morbis
  # One user's chat, kept in Redis for an hour and then gone.
  class History
    TTL = 1.hour
    KEPT = 20
    # A question this old with no answer is treated as lost.
    STUCK_AFTER = 2.minutes

    def initialize(user_id)
      @key = "morbis:chat:#{Rails.env}:#{user_id}"
    end

    # An answer that never came, such as after a restart, shows as failed.
    def messages
      stored.map do |message|
        next message unless message["state"] == "working" && !recent?(message)

        message.merge("state" => "failed", "text" => "No answer arrived.")
      end
    end

    def find(id) = messages.find { |message| message["id"] == id }

    def waiting?
      stored.any? { |message| message["state"] == "working" && recent?(message) }
    end

    def add(role:, text: "", state: "done")
      message = { "id" => SecureRandom.uuid, "role" => role, "text" => text, "state" => state, "cards" => [], "at" => Time.current.utc.iso8601 }
      save(stored.push(message).last(KEPT))
      message
    end

    # Returns the changed message, or nil if the chat was cleared meanwhile.
    def update(id, changes)
      all = stored
      message = all.find { |one| one["id"] == id } or return
      message.merge!(changes.stringify_keys)
      save(all)
      message
    end

    def clear
      with_redis { |redis| redis.del(@key) }
    end

    private

    def stored
      with_redis { |redis| JSON.parse(redis.get(@key) || "[]") }
    end

    def recent?(message) = Time.iso8601(message["at"]) > STUCK_AFTER.ago

    def save(all)
      with_redis { |redis| redis.set(@key, JSON.generate(all), ex: TTL.to_i) }
    end

    def with_redis
      redis = Redis.new(url: Rails.configuration.x.redis_url, timeout: 2)
      yield redis
    ensure
      redis&.close
    end
  end
end
