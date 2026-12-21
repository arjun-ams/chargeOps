# Sample network for your own computer. Safe to run again: existing rows are left alone.
# It does nothing outside development, so tests and servers never get sample accounts.
return unless Rails.env.development?

password = ENV.fetch("SEED_PASSWORD") { SecureRandom.alphanumeric(12) }
new_accounts = User::ROLES.filter_map do |role|
  email = "#{role}@chargeops.test"
  if (user = User.find_by(email_address: email))
    user.update!(password:) if ENV["SEED_PASSWORD"]
    next
  end

  User.create!(email_address: email, name: role.capitalize, role:, password:)
  email
end

sites = {
  "Koramangala" => [ "80 Feet Road, Koramangala, Bengaluru", 1800, 2000, "KR", 8 ],
  "Indiranagar" => [ "100 Feet Road, Indiranagar, Bengaluru", 1900, 2000, "IN", 6 ],
  "Whitefield" => [ "ITPL Main Road, Whitefield, Bengaluru", 1700, 1500, "WF", 6 ]
}

sites.each do |name, (address, rate, fee, prefix, count)|
  site = Site.find_by(name:) || Site.create!(name:, address:, tariff: Tariff.new(rate_paise_per_kwh: rate, session_fee_paise: fee))

  1.upto(count) do |number|
    identity = format("%s-%02d", prefix, number + (prefix == "KR" ? 7 : 0))
    next if Charger.exists?(identity:)

    charger = Charger.new(site:, identity:, password: SecureRandom.hex(20), max_power_w: number.even? ? 60_000 : 30_000)
    charger.connectors.build(number: 1)
    charger.connectors.build(number: 2) if number.even?
    charger.save!
  end
end

[ "Asha Rao", "Vikram Shetty", "Meera Nair", "Rahul Verma", "Divya Iyer",
  "Imran Khan", "Sneha Reddy", "Arvind Menon", "Priya Das", "Karthik Bhat" ].each_with_index do |name, index|
  customer = Customer.find_or_create_by!(name:) { |row| row.email = "#{name.parameterize}@example.com" }
  IdTag.find_or_create_by!(code: format("RFID-%03d", 123 + index)) { |tag| tag.customer = customer }
end

puts "Sample data ready: #{Site.count} sites, #{Charger.count} chargers, #{Customer.count} customers."
puts "New sign-ins (#{new_accounts.join(', ')}) use the password: #{password}" if new_accounts.any?
