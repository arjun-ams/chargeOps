class ConnectorsController < ApplicationController
  def create
    authorize Connector
    charger = Charger.find(params[:charger_id])
    connector = Network::AddConnector.call(charger)

    if connector.persisted?
      redirect_to charger, notice: "Connector #{connector.number} added."
    else
      redirect_to charger, alert: "A charger can have #{Charger::MAX_CONNECTORS} connectors at most."
    end
  end
end
