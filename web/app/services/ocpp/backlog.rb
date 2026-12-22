module Ocpp
  # Is the consumer keeping up? If not, a quiet charger may only be waiting in the queue.
  class Backlog
    LIMIT = 10.seconds

    def self.behind?(redis: Redis.new(url: Rails.configuration.x.redis_url, timeout: 1))
      oldest = [ unfinished(redis), unread(redis) ].compact.map { |id| id.split("-").first.to_i }.min
      oldest.present? && Time.at(oldest / 1000.0) < LIMIT.ago
    rescue Redis::CommandError => error
      # No stream yet means nothing is waiting.
      !error.message.include?("no such key")
    rescue Redis::BaseError
      true
    ensure
      redis&.close
    end

    # Read by the consumer but not marked done.
    def self.unfinished(redis)
      redis.xpending(Consumer::STREAM, Consumer::GROUP)["min_entry_id"]
    rescue Redis::CommandError => error
      raise unless error.message.start_with?("NOGROUP")
    end

    # Not read by the consumer at all.
    def self.unread(redis)
      group = redis.xinfo(:groups, Consumer::STREAM).find { |item| item["name"] == Consumer::GROUP }
      from = group ? "(#{group['last-delivered-id']}" : "-"
      redis.xrange(Consumer::STREAM, from, "+", count: 1).dig(0, 0)
    end
    private_class_method :unfinished, :unread
  end
end
