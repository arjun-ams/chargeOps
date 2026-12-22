module Network
  # Everything the live part of a charger's page shows.
  class ChargerDetails
    attr_reader :charger, :events, :sessions, :commands, :cards

    def self.load(charger_id) = new(charger_id)

    def initialize(charger_id)
      @charger = Charger.includes(:connectors).find(charger_id)
      plugs = charger.connectors.map(&:id)
      @power = charger.online? ? LivePower.call(charger.connectors) : {}
      @active = ChargingSession.where(connector_id: plugs, status: "active").index_by(&:connector_id)
      @events = ChargerEvent.includes(:connector).where(charger_id: charger.id).order(occurred_at: :desc, id: :desc).limit(20).to_a
      @commands = Command.includes(:connector, :requested_by).where(charger_id: charger.id).order(created_at: :desc, id: :desc).limit(10).to_a
      @cards = IdTag.includes(:customer).where(status: "active").order(:code).to_a
      @sessions = ChargingSession.includes(:customer, :connector, :bill).where(connector_id: plugs).order(started_at: :desc).limit(10).to_a
    end

    def power_w(connector) = @power.fetch(connector.id, 0)
    def active_session(connector) = @active[connector.id]
  end
end
