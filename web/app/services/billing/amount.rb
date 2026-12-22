module Billing
  # What a charge costs, in whole paise. The live page and the bill use this one sum.
  Amount = Data.define(:energy_wh, :energy_paise, :fee_paise) do
    def self.for(session)
      return new(energy_wh: 0, energy_paise: 0, fee_paise: 0) if session.status == "rejected"

      energy_wh = [ (session.end_wh || session.latest_wh) - session.start_wh, 0 ].max
      # Half a paisa rounds up, without ever leaving whole numbers.
      energy_paise = (energy_wh * session.rate_paise_per_kwh + 500) / 1000
      new(energy_wh:, energy_paise:, fee_paise: session.session_fee_paise)
    end

    def total_paise = energy_paise + fee_paise
  end
end
