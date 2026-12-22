namespace :simulator do
  desc "Give a charger the password its simulator uses (your own computer only)"
  task :set_password, [ :identity ] => :environment do |_task, args|
    abort "Only for development." unless Rails.env.development?

    charger = Simulation::SetPassword.call(args.fetch(:identity).upcase)
    puts "#{charger.identity} now has its simulator password."
  end

  desc "Set simulator passwords for the sample network and list the fleet (your own computer only)"
  task :prepare_fleet, [ :single ] => :environment do |_task, args|
    abort "Only for development." unless Rails.env.development?

    puts Simulation::PrepareFleet.call(single: args.fetch(:single).upcase).join(",")
  end
end
