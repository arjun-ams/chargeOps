module Morbis
  # The small table under an answer, made from what a tool returned, with a link to its source.
  class Card
    ROWS = 8
    PATHS = Rails.application.routes.url_helpers

    def self.from(tool, result)
      return if result[:error]

      case tool
      when "list_chargers"
        build("Chargers", [ "Charger", "Site", "Status" ], result[:chargers].map { |c| [ c[:charger], c[:site], c[:status] ] },
          PATHS.chargers_path, "Chargers")
      when "charger_status"
        build("#{result[:charger]} now", [ "Plug", "Status" ], result[:plugs].map { |p| [ p[:number], p[:status] ] },
          *charger_source(result[:charger]))
      when "fault_history"
        # A quiet night still gets a row, so the answer always links to its source.
        rows = result[:faults].map { |f| [ clock(f[:at]), f[:plug] || "—", f[:error_code] || "Unknown" ] } +
          result[:went_offline].map { |at| [ clock(at), "—", "Went offline" ] }
        build("Faults and drops on #{result[:charger]}", [ "Time", "Plug", "What" ],
          rows.presence || [ [ "—", "—", "None in this time" ] ], *charger_source(result[:charger]))
      when "session_details"
        first = result[:sessions].first
        first && build("Sessions", [ "Session", "Charger", "kWh", "Cost" ],
          result[:sessions].map { |s| [ s[:session_id], s[:charger], s[:kwh], s[:cost] ] },
          PATHS.charging_session_path(first[:session_id]), "Session #{first[:session_id]}")
      when "site_summary"
        return all_sites(result) if result[:sites]

        build("#{result[:site]} on #{result[:date]}", [ "Measure", "Value" ], [
          [ "Charges finished", result[:charges_finished] ], [ "Energy billed (kWh)", result[:kwh_billed] ],
          [ "Revenue", result[:revenue] ], [ "Uptime (%)", result[:uptime_percent] || "—" ], [ "Faults", result[:faults] ]
        ], PATHS.sites_path, "Sites")
      end
    end

    # The total comes first, so a long list of sites can never cut it off.
    def self.all_sites(result)
      rows = [ result.merge(site: "All sites") ] + result[:sites]
      build("All sites on #{result[:date]}", [ "Site", "Charges", "Energy (kWh)", "Revenue" ],
        rows.map { |row| row.values_at(:site, :charges_finished, :kwh_billed, :revenue) }, PATHS.sites_path, "Sites")
    end

    def self.build(title, headers, rows, path, label)
      return if rows.empty?

      { "title" => title, "headers" => headers, "rows" => rows.first(ROWS).map { |row| row.map(&:to_s) },
        "more" => [ rows.size - ROWS, 0 ].max, "path" => path, "source" => label }
    end

    def self.charger_source(identity)
      id = Charger.where(identity: identity).pick(:id)
      [ id ? PATHS.charger_path(id) : PATHS.chargers_path, identity ]
    end

    def self.clock(time) = I18n.l(Time.zone.iso8601(time), format: :short)

    private_class_method :all_sites, :build, :charger_source, :clock
  end
end
