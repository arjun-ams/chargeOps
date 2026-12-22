module Ocpp
  module Handlers
    class MeterValues
      ENERGY = "Energy.Active.Import.Register"
      POWER = "Power.Active.Import"

      def self.call(charger, message)
        session = SessionLookup.call(charger, message.payload["transactionId"])
        if session.nil? || session.status == "rejected"
          Rails.logger.warn("#{charger.identity} sent readings for no open charge: #{message.payload['transactionId'].inspect}")
        else
          message.payload.fetch("meterValue").each { |reading| save(session, reading) }
        end
        {}
      end

      def self.save(session, reading)
        samples = reading.fetch("sampledValue")
        energy = whole_number(samples, ENERGY, "kWh")
        return unless energy

        measured_at = Time.iso8601(reading.fetch("timestamp"))
        ActiveRecord::Base.transaction do
          MeterValue.find_or_create_by!(charging_session_id: session.id, measured_at: measured_at) do |value|
            value.charging_session = session
            value.energy_wh = energy
            value.power_w = whole_number(samples, POWER, "kW")
          end
          # The total only goes up, and a finished charge keeps its figures.
          if session.status == "active" && energy > session.latest_wh
            session.update!(latest_wh: energy, energy_increased_at: measured_at)
          end
        end
      end

      # The total across phases, in Wh or W. OCPP leaves the measurand out for energy.
      def self.whole_number(samples, measurand, thousands_unit)
        sample = samples.find do |candidate|
          candidate.fetch("measurand", ENERGY) == measurand && candidate["phase"].blank? && candidate["format"] != "SignedData"
        end
        return unless sample

        value = BigDecimal(sample.fetch("value"))
        value *= 1000 if sample["unit"] == thousands_unit
        value.round
      end
      private_class_method :save, :whole_number
    end
  end
end
