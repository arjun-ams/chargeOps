# Two weeks of pretend history for a demo, on top of db/seeds.rb. Run by simulator/demo.sh.
# Only on your own computer, and only into an empty demo database.
abort "Demo data is for development only." unless Rails.env.development?
abort "Set DEMO=1: this must only run on the demo copy (bash simulator/demo.sh)." unless ENV["DEMO"] == "1"

if ChargingSession.exists?
  puts "This database already has charging sessions, so nothing was added."
  return
end

random = Random.new(2026)
now = Time.current
midnight = now.beginning_of_day
tags = IdTag.order(:code).pluck(:code, :customer_id)
sites = Site.includes(:tariff, chargers: :connectors).order(:id).to_a

ApplicationRecord.transaction do
  # Planned first, then saved in time order, as real charges arrive.
  planned = []
  sites.each do |site|
    site.chargers.each do |charger|
      charger.connectors.each do |connector|
        meter = random.rand(10_000..90_000)
        14.downto(0) do |days_ago|
          # One to three cars a day on each plug, one after another.
          free_from = midnight - days_ago.days + random.rand(6.0..10.0).hours
          random.rand(1..3).times do
            started = free_from + random.rand(0.2..3.0).hours
            minutes = random.rand(25..85)
            ended = started + minutes.minutes
            break if ended > now - 10.minutes

            power = (charger.max_power_w * random.rand(0.45..0.75)).round
            energy = [ (power * minutes / 60.0).round, 45_000 ].min
            code, customer_id = tags.sample(random: random)
            planned << { connector_id: connector.id, customer_id: customer_id, id_tag_code: code,
              status: "completed", started_at: started, ended_at: ended, start_wh: meter, latest_wh: meter + energy,
              end_wh: meter + energy, energy_increased_at: ended, rate_paise_per_kwh: site.tariff.rate_paise_per_kwh,
              session_fee_paise: site.tariff.session_fee_paise, stop_reason: "Local", created_at: started, updated_at: ended }

            meter += energy
            free_from = ended
          end
        end
      end
    end
  end

  planned.sort_by { |row| row[:started_at] }.each do |row|
    session = ChargingSession.create!(row)
    minutes = ((session.ended_at - session.started_at) / 60).round
    energy = session.end_wh - session.start_wh
    steps = minutes / 5
    MeterValue.insert_all!((0..steps).map do |step|
      { charging_session_id: session.id, measured_at: session.started_at + (step * 5).minutes,
        energy_wh: session.start_wh + energy * step / steps, power_w: energy * 60 / minutes }
    end)
    Billing::CreateBill.call(session)&.update_columns(created_at: session.ended_at, updated_at: session.ended_at)
  end

  # A few charges where the stop never arrived, waiting for a person.
  ChargingSession.where(ended_at: (now - 2.days)..).order(:id).limit(3).each do |session|
    session.update!(review_reason: "missing_stop", stop_reason: nil)
  end

  chargers = Charger.includes(:connectors).index_by(&:identity)
  drop = lambda do |charger, from, to, connector: nil, error: nil|
    Alert.create!(kind: error ? "fault" : "offline", charger_id: charger.id, connector_id: connector&.id,
      error_code: error, opened_at: from, resolved_at: to, notified_at: from, created_at: from, updated_at: to || from)
  end
  event = lambda do |charger, at, kind, status = nil, connector: nil, error: nil|
    ChargerEvent.create!(charger_id: charger.id, connector_id: connector&.id, kind: kind, status: status,
      error_code: error, occurred_at: at, created_at: at, updated_at: at)
  end

  # Last night KR-12 faulted, recovered, then lost its connection.
  kr12 = chargers.fetch("KR-12")
  plug = kr12.connectors.first
  fault_at = midnight - 20.minutes
  event.call(kr12, fault_at, "status", "Faulted", connector: plug, error: "GroundFailure")
  event.call(kr12, fault_at + 15.minutes, "status", "Available", connector: plug, error: "NoError")
  drop.call(kr12, fault_at, fault_at + 15.minutes, connector: plug, error: "GroundFailure")
  offline_at = [ midnight + 1.hour + 42.minutes, now - 30.minutes ].min
  event.call(kr12, offline_at, "offline")
  event.call(kr12, offline_at + 9.minutes, "online")
  drop.call(kr12, offline_at, offline_at + 9.minutes)

  # WF-05 is still down, so there is one broken charger to find.
  wf05 = chargers.fetch("WF-05")
  down_at = [ midnight + 2.hours + 10.minutes, now - 20.minutes ].min
  wf05.update_columns(online: false, last_seen_at: down_at)
  event.call(wf05, down_at, "offline")
  drop.call(wf05, down_at, nil)

  # The bell starts clean, so a fault raised during the demo stands out.
  User.update_all(alerts_seen_at: now)
end

puts "Demo history ready: #{ChargingSession.count} sessions, #{Bill.count} bills, #{Alert.count} alerts."
