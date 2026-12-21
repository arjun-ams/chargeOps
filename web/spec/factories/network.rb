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
    number { Connector.where(charger_id: charger.id).maximum(:number).to_i + 1 }
  end

  factory :customer do
    sequence(:name) { |n| "Customer #{n}" }
  end

  factory :id_tag do
    customer
    sequence(:code) { |n| "RFID-#{n}" }
  end

  factory :charging_session do
    connector
    sequence(:id_tag_code) { |n| "RFID-#{n}" }
    started_at { Time.current }
    energy_increased_at { started_at }
    start_wh { 1000 }
    latest_wh { 1000 }
    rate_paise_per_kwh { 1800 }
    session_fee_paise { 2000 }
  end

  factory :audit_log do
    source { "console" }
    action { "site.created" }
  end
end
