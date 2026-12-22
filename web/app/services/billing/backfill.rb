module Billing
  # Bills the charges that ended before bills existed. Safe to run again.
  class Backfill
    def self.call
      ChargingSession.where(status: "completed").where.missing(:bill).find_each.count do |session|
        session.with_lock { CreateBill.call(session) }
      end
    end
  end
end
