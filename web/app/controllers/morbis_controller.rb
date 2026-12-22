class MorbisController < ApplicationController
  MAX_LENGTH = 500
  # One web process, so counting in memory is enough.
  LIMITS = ActiveSupport::Cache::MemoryStore.new

  rate_limit to: 10, within: 1.minute, only: :create, store: LIMITS, by: -> { Current.user&.id || request.remote_ip },
    with: -> { redirect_to ask_path, alert: "That is a lot of questions. Wait a minute.", status: :see_other }

  def show
    authorize :morbis
    # A question from the Home bar starts a new chat. It is cleared when the question is sent.
    @messages = params[:question].present? ? [] : history.messages
  end

  # Answers with turbo streams, so the page that is already listening is not reloaded.
  def create
    authorize :morbis
    question = params[:question].to_s.strip.first(MAX_LENGTH)
    return redirect_to(ask_path, alert: "Type a question first.", status: :see_other) if question.empty?

    fresh = params[:fresh].present?
    return redirect_to(ask_path, alert: "Wait for the answer to your last question.", status: :see_other) if !fresh && history.waiting?

    @question, @answer = Morbis::Start.call(Current.user, question, fresh: fresh)

    respond_to do |format|
      format.turbo_stream
      format.html { redirect_to ask_path, status: :see_other }
    end
  rescue Morbis::Allowance::Spent => error
    redirect_to ask_path, alert: error.message, status: :see_other
  end

  def destroy
    authorize :morbis
    history.clear

    redirect_to ask_path, status: :see_other
  end

  private

  def history
    @history ||= Morbis::History.new(Current.user.id)
  end
end
