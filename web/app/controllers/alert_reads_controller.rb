# Opening the bell marks everything so far as read, for this person only.
class AlertReadsController < ApplicationController
  def create
    authorize Alert, :seen?
    Current.user.update_columns(alerts_seen_at: Time.current)
    render turbo_stream: turbo_stream.replace("bell-count", BellCountComponent.new(0))
  end
end
