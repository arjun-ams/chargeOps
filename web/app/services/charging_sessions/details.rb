module ChargingSessions
  # Everything the live session page shows.
  class Details
    # Enough for a smooth line, however long the charge is.
    MAX_POINTS = 120

    Point = Data.define(:time, :energy_wh)

    attr_reader :session, :charger, :amount, :points, :bill, :power_w, :last_reading_at, :stop_command

    def self.load(id) = new(id)

    def initialize(id)
      @session = ChargingSession.includes(:customer, :reviewed_by, connector: { charger: :site }).find(id)
      @charger = session.connector.charger
      @amount = Billing::Amount.for(session)
      @bill = Bill.find_by(charging_session_id: session.id)

      readings = MeterValue.where(charging_session_id: session.id).order(:measured_at).pluck(:measured_at, :energy_wh, :power_w, :created_at)
      @last_reading_at = readings.last&.first
      @power_w = flowing?(readings.last) ? readings.last[2] : 0
      @points = thin([ Point.new(session.started_at, 0) ] + readings.map { |at, wh, *| Point.new(at, [ wh - session.start_wh, 0 ].max) })
      @stop_command = Command.where(charging_session_id: session.id, kind: "remote_stop").order(:created_at).last
    end

    def active? = session.status == "active"
    def minutes = ((session.ended_at || Time.current) - session.started_at).to_i / 60

    private

    def flowing?(reading)
      return false unless reading && active? && charger.online? && session.connector.status == "Charging"

      reading[2].to_i.positive? && reading[3] > Network::LivePower::FRESH.ago
    end

    # Keeps the first and the last, and an even spread between.
    def thin(points)
      return points if points.size <= MAX_POINTS

      step = (points.size - 1).fdiv(MAX_POINTS - 1)
      Array.new(MAX_POINTS) { |index| points[(index * step).round] }
    end
  end
end
