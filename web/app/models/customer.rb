class Customer < ApplicationRecord
  has_many :id_tags, -> { order(:code) }, dependent: :destroy, inverse_of: :customer

  validates :name, presence: true
  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }, allow_blank: true
end
