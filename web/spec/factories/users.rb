FactoryBot.define do
  factory :user do
    sequence(:email_address) { |n| "user#{n}@example.com" }
    name { "Test User" }
    password { "test-password" }
    role { "viewer" }

    trait(:admin) { role { "admin" } }
    trait(:operator) { role { "operator" } }
  end
end
