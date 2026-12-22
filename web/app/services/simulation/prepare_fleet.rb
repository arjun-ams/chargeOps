module Simulation
  # Sets simulator passwords for the sample network and lists the chargers the fleet should play.
  # Other chargers, such as test ones, are left alone.
  class PrepareFleet
    SAMPLE = /\A(KR|IN|WF)-\d\d\z/

    # "single" is played by the other simulator, so it gets a password but is not listed.
    def self.call(single:, secret: ENV["SIM_SECRET"])
      chargers = Charger.includes(:connectors).order(:identity).select { |charger| charger.identity.match?(SAMPLE) }
      chargers.each { |charger| SetPassword.call(charger.identity, secret:) }

      chargers.reject { |charger| charger.identity == single }.map do |charger|
        "#{charger.identity}:#{[ charger.connectors.size, 1 ].max}:#{charger.max_power_w}"
      end
    end
  end
end
