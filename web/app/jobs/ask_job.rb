# Talking to the AI takes seconds, so it never happens inside a web request. Not retried.
class AskJob < ApplicationJob
  def perform(user_id, message_id)
    user = User.find_by(id: user_id)
    Morbis::Answer.call(user, message_id) if user
  end
end
