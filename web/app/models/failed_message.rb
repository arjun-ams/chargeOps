# A charger message that failed 3 times and was set aside for a person to look at.
class FailedMessage < ApplicationRecord
  validates :stream_entry_id, :charger_identity, :action, :error, presence: true
end
