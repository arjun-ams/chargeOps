module Morbis
  # Puts a question in the user's chat and has it answered in the background.
  class Start
    def self.call(user, text)
      history = History.new(user.id)
      question = history.add(role: "user", text: text)
      answer = history.add(role: "assistant", state: "working")
      AskJob.perform_later(user.id, answer["id"])

      [ question, answer ]
    end
  end
end
