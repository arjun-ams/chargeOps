module Network
  # Everything the Home screen shows, loaded in a few queries so components need none.
  class Snapshot
    attr_reader :sites, :energy_today_wh, :sessions_today, :cars

    def self.load = new

    def initialize
      @sites = Site.includes(chargers: :connectors).order(:name).to_a
      @power = LivePower.call(chargers.select(&:online?).flat_map(&:connectors))

      today = ChargingSession.where.not(status: "rejected").where(started_at: Time.zone.now.all_day)
      @sessions_today = today.count
      @energy_today_wh = today.sum("latest_wh - start_wh")
      # Only plugs that are charging now: an unfinished session on a silent charger is not a car.
      @cars = chargers.select(&:online?).flat_map(&:connectors).count { |plug| plug.status == "Charging" }
    end

    def chargers = @chargers ||= sites.flat_map { |site| chargers_of(site) }
    def chargers_of(site) = site.chargers.sort_by(&:identity)

    def power_w(charger) = charger.connectors.sum { |connector| @power.fetch(connector.id, 0) }
    def total_power_w = @power.values.sum
    def online_count = chargers.count(&:online?)
    def faulted = chargers.select { |charger| charger.display_status == "Faulted" }
    def offline = chargers.reject(&:online?)
  end
end
