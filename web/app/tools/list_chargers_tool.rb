class ListChargersTool < BaseTool
  self.description = "Lists chargers with their status and when each was last heard from."
  input :site, "Site name"
  input :status, "Only chargers in this state", values: %w[ online offline available charging faulted ]

  private

  def perform
    chargers = Charger.includes(:site, :connectors).order(:identity)
    chargers = chargers.where(site_id: find_site.id) if self[:site]
    chargers = chargers.to_a.select { |charger| wanted?(charger) }

    { count: chargers.size, chargers: chargers.map { |charger|
      { charger: charger.identity, site: charger.site.name, status: charger.display_status, last_heartbeat: stamp(charger.last_seen_at) }
    } }
  end

  def wanted?(charger)
    case self[:status]
    when nil then true
    when "online" then charger.online?
    else charger.display_status.casecmp?(self[:status])
    end
  end
end
