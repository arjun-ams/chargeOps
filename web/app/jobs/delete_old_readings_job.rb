# Every night. Sessions keep their totals; only the readings between go.
class DeleteOldReadingsJob < ApplicationJob
  KEEP = 90.days

  def perform
    deleted = MeterValue.where(measured_at: ...KEEP.ago).in_batches(of: 5_000).delete_all
    Rails.logger.info("Deleted #{deleted} meter readings older than #{KEEP.inspect}")
  end
end
