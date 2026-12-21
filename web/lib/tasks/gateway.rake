namespace :gateway do
  desc "Copy charger logins to Redis for the gateway"
  task sync: :environment do
    abort "Could not reach Redis." unless Gateway::SyncChargers.call
  end
end
