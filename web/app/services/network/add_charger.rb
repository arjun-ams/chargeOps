module Network
  # Creates a charger with its plugs and a password that is shown only once.
  class AddCharger
    Result = Data.define(:charger, :password)

    MAX_CONNECTORS = 4

    def self.call(site:, attributes:, connector_count:)
      password = SecureRandom.hex(20)
      charger = Charger.new(attributes.to_h.merge(site:, password:))
      connector_count.to_i.clamp(1, MAX_CONNECTORS).times { |index| charger.connectors.build(number: index + 1) }
      Records::Save.call(charger, action: "charger.created")

      Result.new(charger:, password:)
    end
  end
end
