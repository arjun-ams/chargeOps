FactoryBot.define do
  factory :site do
    sequence(:name) { |n| "Site #{n}" }
    address { "1 Test Road" }
    tariff { association(:tariff, site: instance) }
  end

  factory :tariff do
    site
    rate_paise_per_kwh { 1800 }
    session_fee_paise { 2000 }
  end

  factory :charger do
    site
    sequence(:identity) { |n| "CH-#{n}" }
    password { "test-charger-password" }
    max_power_w { 60_000 }
  end

  factory :connector do
    charger
    sequence(:number)
  end

  factory :customer do
    sequence(:name) { |n| "Customer #{n}" }
  end

  factory :id_tag do
    customer
    sequence(:code) { |n| "RFID-#{n}" }
  end

  factory :audit_log do
    source { "console" }
    action { "site.created" }
  end
end
