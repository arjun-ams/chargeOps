module Network
  class AddConnector
    def self.call(charger)
      connector = Connector.new(charger:, number: Connector.where(charger:).maximum(:number).to_i + 1)
      Records::Save.call(connector, action: "connector.created")
      connector
    end
  end
end
