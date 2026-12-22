# Holds the charger WebSockets and passes messages to and from Redis.
# It makes no decisions and never touches Postgres.
require "async"
require "async/websocket/adapters/rack"
require "bcrypt"
require "json"
require "redis"
require "securerandom"
require "time"

module Gateway
  def self.log(event, **details)
    $stdout.puts(JSON.generate({ at: Time.now.utc.iso8601(3), event: event }.merge(details)))
  end
end

require_relative "gateway/bus"
require_relative "gateway/login"
require_relative "gateway/connections"
require_relative "gateway/connection"
require_relative "gateway/commands"
require_relative "gateway/app"
