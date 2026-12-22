module Alerts
  # Marks open alerts as resolved, because the problem went away.
  class Resolve
    def self.call(scope)
      count = scope.open.update_all(resolved_at: Time.current, updated_at: Time.current)
      Alerts.changed if count.positive?
      count
    end
  end
end
