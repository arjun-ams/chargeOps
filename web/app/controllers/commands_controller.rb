class CommandsController < ApplicationController
  def create
    authorize Command
    charger = Charger.includes(:connectors).find(params[:charger_id])
    command = Commands::Send.call(charger: charger, user: Current.user, kind: params[:kind],
      connector_id: params[:connector_id], id_tag_id: params[:id_tag_id], reset_type: params[:reset_type])
    redirect_back_or_to charger, notice: "#{command.label}: sending.", status: :see_other
  rescue Commands::NotPossible => error
    redirect_to charger_path(params[:charger_id]), alert: error.message, status: :see_other
  end
end
