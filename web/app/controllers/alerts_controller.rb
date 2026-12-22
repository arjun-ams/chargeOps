class AlertsController < ApplicationController
  def index
    authorize Alert
    @alerts = notifications.latest(100)
  end
end
