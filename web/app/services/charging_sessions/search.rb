module ChargingSessions
  # One page of sessions, newest first. An id is the order they started in.
  class Search
    PER_PAGE = 50
    STATES = { "charging" => "Charging", "finished" => "Finished", "refused" => "Refused", "review" => "Needs a check" }.freeze

    Page = Data.define(:sessions, :older)

    def self.call(state: nil, charger_id: nil, customer_id: nil, before: nil)
      scope = ChargingSession.includes(:customer, :bill, connector: :charger).order(id: :desc)
      scope = filter(scope, state)
      scope = scope.where(connector_id: Connector.where(charger_id: charger_id).select(:id)) if charger_id.present?
      scope = scope.where(customer_id: customer_id) if customer_id
      scope = scope.where(id: ...before.to_i) if before.present?

      # One extra row tells whether there is an older page.
      rows = scope.limit(PER_PAGE + 1).to_a
      Page.new(sessions: rows.first(PER_PAGE), older: (rows[PER_PAGE - 1].id if rows.size > PER_PAGE))
    end

    def self.filter(scope, state)
      case state
      when "charging" then scope.where(status: "active")
      when "finished" then scope.where(status: "completed")
      when "refused" then scope.where(status: "rejected")
      when "review" then scope.merge(ChargingSession.awaiting_review)
      else scope
      end
    end
    private_class_method :filter
  end
end
