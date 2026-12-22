class ChargingSessionsController < ApplicationController
  def show
    authorize ChargingSession.find(params[:id])
    @details = ChargingSessions::Details.load(params[:id])
  end
end
