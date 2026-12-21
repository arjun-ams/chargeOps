module Gateway
  # Who is connected now. Held in memory, so one gateway process only.
  class Connections
    def initialize
      @by_charger = {}
    end

    # A charger has one connection: a newer one closes the older one.
    def add(connection)
      older = @by_charger[connection.charger]
      @by_charger[connection.charger] = connection
      older&.close
    end

    def remove(connection)
      @by_charger.delete(connection.charger) if @by_charger[connection.charger].equal?(connection)
    end

    def [](charger) = @by_charger[charger]
  end
end
