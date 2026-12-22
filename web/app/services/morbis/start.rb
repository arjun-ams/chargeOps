module Morbis
  # Puts a question in the user's chat and has it answered in the background.
  # Every question goes through here, so the daily limit sits here.
  class Start
    # fresh: begin a new chat. A refused question leaves the old one alone.
    def self.call(user, text, fresh: false)
      Allowance.spend!(user)

      history = History.new(user.id)
      history.clear if fresh
      question = history.add(role: "user", text: text)
      answer = history.add(role: "assistant", state: "working")
      AskJob.perform_later(user.id, answer["id"])

      [ question, answer ]
    end
  end
end
