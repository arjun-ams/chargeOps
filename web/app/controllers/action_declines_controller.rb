class ActionDeclinesController < ApplicationController
  def create
    action = authorize PendingAction.find(params[:pending_action_id]), :decline?
    Actions::Decline.call(action, by: Current.user)

    redirect_back_or_to root_path, notice: "Declined. Nothing was sent.", status: :see_other
  rescue Actions::NotPossible => error
    redirect_back_or_to root_path, alert: error.message, status: :see_other
  end
end
