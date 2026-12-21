require_relative "lib/gateway"

$stdout.sync = true

run Gateway::App.new(bus: Gateway::Bus.new(ENV.fetch("REDIS_URL", "redis://localhost:6379/0")))
