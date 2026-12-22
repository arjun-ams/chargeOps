# Runs many pretend chargers in one process. Started by simulator/fleet.sh.
# FLEET is "ID:plugs:max watts" for each charger, separated by commas.
require "async"
require_relative "charger"

$stdout.sync = true
secret = ENV.fetch("SIM_SECRET")
# Chargers that never answer commands, such as "WF-06".
silent = ENV.fetch("SILENT", "").split(",")

Async do |task|
  ENV.fetch("FLEET").split(",").each do |entry|
    identity, plugs, max_power_w = entry.split(":")
    charger = FleetCharger.new(identity, plugs: Integer(plugs), max_power_w: Integer(max_power_w), secret: secret, silent: silent.include?(identity))

    task.async do
      wait = 1
      loop do
        charger.connect do
          charger.boot
          puts "#{identity} connected"
          wait = 1
          charger.live
        end
      rescue StandardError => error
        puts "#{identity} lost its connection (#{error.class}: #{error.message}); again in #{wait} s"
        sleep wait
        wait = [ wait * 2, 30 ].min
      end
    end
  end
end
