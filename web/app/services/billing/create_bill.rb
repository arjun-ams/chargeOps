module Billing
  # Bills a finished session. Call it inside the transaction that closes the session.
  class CreateBill
    def self.call(session)
      return unless billable?(session)

      amount = Amount.for(session)
      # A late stop corrects the bill made from the last reading; there is never a second one.
      bill = Bill.find_or_initialize_by(charging_session_id: session.id)
      bill.update!(customer_id: session.customer_id, energy_wh: amount.energy_wh,
        rate_paise_per_kwh: session.rate_paise_per_kwh, energy_paise: amount.energy_paise,
        fee_paise: amount.fee_paise, total_paise: amount.total_paise)
      bill
    end

    def self.billable?(session)
      session.status == "completed" && session.customer_id.present? && session.end_wh.present? && session.end_wh >= session.start_wh
    end
    private_class_method :billable?
  end
end
