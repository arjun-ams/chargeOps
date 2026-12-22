class ChargingSessionsController < ApplicationController
  def index
    authorize ChargingSession
    @page = ChargingSessions::Search.call(state: params[:state], charger_id: params[:charger_id], before: params[:before])
    @chargers = Charger.order(:identity).pluck(:identity, :id)
  end

  def show
    authorize ChargingSession.find(params[:id])
    @details = ChargingSessions::Details.load(params[:id])
  end
end
