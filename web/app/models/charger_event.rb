# One line of a charger's diary.
class ChargerEvent < ApplicationRecord
  KINDS = %w[ boot online offline status ].freeze

  belongs_to :charger
  belongs_to :connector, optional: true

  validates :kind, inclusion: { in: KINDS }
  validates :status, inclusion: { in: Ocpp::STATUSES }, allow_nil: true
  validates :occurred_at, presence: true
end
