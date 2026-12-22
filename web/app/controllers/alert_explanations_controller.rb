# "Explain this": a new chat with Morbis about one alert. Only the alert's number is taken from the browser.
class AlertExplanationsController < ApplicationController
  rate_limit to: 10, within: 1.minute, store: MorbisController::LIMITS, by: -> { Current.user&.id || request.remote_ip },
    with: -> { redirect_to ask_path, alert: "That is a lot of questions. Wait a minute.", status: :see_other }

  def create
    alert = authorize Alert.includes(:charger, :connector).find(params[:alert_id]), :explain?
    history = Morbis::History.new(Current.user.id)
    return redirect_to(ask_path, alert: "Wait for the answer to your last question.", status: :see_other) if history.waiting?

    Morbis::Start.call(Current.user, Alerts::Question.for(alert), fresh: true)

    redirect_to ask_path, status: :see_other
  rescue Morbis::Allowance::Spent => error
    redirect_to ask_path, alert: error.message, status: :see_other
  end
end
