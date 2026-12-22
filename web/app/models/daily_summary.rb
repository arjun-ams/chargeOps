# One morning's briefing. "stats" are the numbers the AI was given, so its words can be checked.
class DailySummary < ApplicationRecord
  # What llm_model says when the AI could not be reached.
  NO_MODEL = "none"

  validates :day, presence: true, uniqueness: true
  validates :stats, :body, :llm_model, presence: true

  def self.today = find_by(day: Time.zone.today)

  def written_by_ai? = llm_model != NO_MODEL

  def audit_label = day.to_fs(:long)
end
