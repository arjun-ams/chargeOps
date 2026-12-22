module Billing
  # What a customer has been billed, added up by Postgres.
  class CustomerTotals
    Totals = Data.define(:count, :energy_wh, :total_paise)

    def self.call(customer_id)
      count, energy_wh, total_paise = Bill.where(customer_id: customer_id)
        .pick(Arel.sql("COUNT(*), COALESCE(SUM(energy_wh), 0), COALESCE(SUM(total_paise), 0)"))
      Totals.new(count:, energy_wh: energy_wh.to_i, total_paise: total_paise.to_i)
    end
  end
end
