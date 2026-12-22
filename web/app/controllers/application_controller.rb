class ApplicationController < ActionController::Base
  include Authentication
  include Pundit::Authorization

  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  # Every action must ask a policy. Forgetting to raises an error, so tests fail.
  after_action :verify_authorized

  # The browser keeps no copy, so Back or signing out cannot bring a page back.
  before_action :no_store

  rescue_from Pundit::NotAuthorizedError, with: :deny

  helper_method :notifications

  private

  def notifications
    @notifications ||= Alerts::Inbox.new(Current.user)
  end

  def pundit_user
    Current.user
  end

  def deny
    redirect_back_or_to root_path, alert: "Your role does not allow that.", status: :see_other
  end
end
