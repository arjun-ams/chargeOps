class Customer < ApplicationRecord
  has_many :id_tags, -> { order(:code) }, dependent: :destroy, inverse_of: :customer
  has_many :charging_sessions, dependent: :restrict_with_error

  validates :name, presence: true
  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }, allow_blank: true
  validates :phone, format: { with: /\A\+?[0-9 ()-]{7,20}\z/, message: "must be a phone number, such as +91 98450 12345" }, allow_blank: true

  def audit_label = name
end
