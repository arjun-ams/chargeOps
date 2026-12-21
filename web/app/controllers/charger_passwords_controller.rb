class ChargerPasswordsController < ApplicationController
  def create
    @charger = Charger.includes(:site).find(params[:charger_id])
    authorize @charger, :update?
    @password = Network::ResetChargerPassword.call(@charger)
    render "chargers/password"
  end
end
