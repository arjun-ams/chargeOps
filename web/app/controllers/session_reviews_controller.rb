class SessionReviewsController < ApplicationController
  def create
    session = authorize ChargingSession.find(params[:charging_session_id]), :review?
    ChargingSessions::MarkReviewed.call(session, by: Current.user)

    redirect_to charging_session_path(session), notice: "Marked as checked."
  end
end
