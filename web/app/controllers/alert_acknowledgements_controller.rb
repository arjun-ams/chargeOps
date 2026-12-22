class AlertAcknowledgementsController < ApplicationController
  def create
    alert = authorize Alert.includes(:charger, :connector).find(params[:alert_id]), :acknowledge?
    Alerts::Acknowledge.call(alert, Current.user)
    redirect_back_or_to alerts_path, notice: "You are dealing with: #{alert.title}.", status: :see_other
  end
end
