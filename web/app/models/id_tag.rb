class IdTag < ApplicationRecord
  STATUSES = %w[ active blocked ].freeze

  belongs_to :customer

  # OCPP ignores capital letters in card codes, so one card is always saved one way.
  normalizes :code, with: ->(code) { code.strip.upcase }

  validates :code, presence: true, length: { maximum: 20 }, uniqueness: true
  validates :status, inclusion: { in: STATUSES }

  def audit_label = code
end
