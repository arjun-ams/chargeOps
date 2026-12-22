module Morbis
  # How many questions may still be asked today, for one person and for everyone together.
  class Allowance
    # Raised with words the person can be shown.
    class Spent < StandardError; end

    def self.spend!(user) = new(user).spend!
    def self.left(user) = new(user).left
    def self.user_limit = Rails.configuration.x.morbis_user_limit

    # For tests.
    def self.reset
      with_redis { |redis| redis.scan_each(match: "#{prefix}:*") { |key| redis.del(key) } }
    end

    def self.prefix = "morbis:used:#{Rails.env}"

    def self.with_redis
      redis = Redis.new(url: Rails.configuration.x.redis_url, timeout: 2)
      yield redis
    ensure
      redis&.close
    end

    def initialize(user)
      # The date is India's, so the count starts again at midnight there.
      day = "#{self.class.prefix}:#{Time.zone.today.iso8601}"
      @mine = "#{day}:user:#{user.id}"
      @all = "#{day}:all"
    end

    # Counts first and gives it back if that went over, so two clicks cannot both take the last one.
    def spend!
      self.class.with_redis do |redis|
        mine, all = [ @mine, @all ].map { |key| redis.incr(key).tap { redis.expire(key, 2.days.to_i) } }
        next if mine <= self.class.user_limit && all <= Rails.configuration.x.morbis_daily_limit

        [ @mine, @all ].each { |key| redis.decr(key) }
        raise Spent, mine > self.class.user_limit ? "You have used today's questions. They come back at midnight." :
          "Morbis has reached today's limit. It starts again at midnight."
      end
    end

    def left
      mine, all = self.class.with_redis { |redis| redis.mget(@mine, @all) }.map(&:to_i)
      [ self.class.user_limit - mine, Rails.configuration.x.morbis_daily_limit - all ].min.clamp(0..)
    end
  end
end
