class ConnectorsController < ApplicationController
  def create
    authorize Connector
    charger = Charger.find(params[:charger_id])
    connector = Network::AddConnector.call(charger)

    redirect_to charger, notice: "Connector #{connector.number} added."
  end
end
