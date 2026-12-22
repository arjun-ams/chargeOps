class User < ApplicationRecord
  ROLES = %w[ admin operator viewer ].freeze

  has_secure_password
  has_many :sessions, dependent: :destroy
  has_many :api_tokens, dependent: :destroy

  normalizes :email_address, with: ->(e) { e.strip.downcase }

  validates :name, presence: true
  validates :email_address, presence: true, uniqueness: true
  validates :role, inclusion: { in: ROLES }

  ROLES.each { |role| define_method("#{role}?") { self.role == role } }
end
