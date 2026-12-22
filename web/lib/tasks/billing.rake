namespace :billing do
  desc "Bill finished sessions that have no bill"
  task backfill: :environment do
    puts "Bills added: #{Billing::Backfill.call}"
  end
end
