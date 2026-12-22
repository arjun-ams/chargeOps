module Briefings
  # Has the AI word the numbers, and saves them together. Without the AI, the numbers stand alone.
  class Write
    UNWORDED = "The AI could not be reached, so here are the numbers alone."
    INSTRUCTIONS = <<~TEXT
      You write the morning briefing for the operators of one company's EV chargers in India.
      You get counts from the start of yesterday to 08:00 today. Use only these figures and never invent one or a cause.
      Write plain text with no markdown: two or three short sentences on what happened, then a line "Do first:"
      and up to three numbered actions, most urgent first. If nothing needs doing, say so.
    TEXT

    def self.call(day = Time.zone.today)
      return if DailySummary.exists?(day: day)

      stats = Numbers.call(day)
      body, model = word(stats)
      DailySummary.transaction do
        summary = DailySummary.create!(day: day, stats: stats, body: body, llm_model: model)
        AuditLog.record!(action: "briefing.written", subject: summary, actor: nil, source: "system", details: { "model" => model })
        summary
      end
    end

    # RubyLLM tries twice and then the spare model before it gives up.
    def self.word(stats)
      chat = RubyLLM.chat(model: Rails.configuration.x.morbis_model, provider: :gemini)
      chat.with_fallbacks(Rails.configuration.x.morbis_spare_model)
      chat.with_instructions(INSTRUCTIONS)
      answer = chat.ask(JSON.generate(stats))
      text = answer.content.to_s.strip.truncate(1200)

      text.empty? ? [ UNWORDED, DailySummary::NO_MODEL ] : [ text, answer.model_id.presence || Rails.configuration.x.morbis_model ]
    rescue StandardError => error
      Rails.logger.error("Morning briefing was not worded: #{error.class}: #{error.message.to_s.truncate(300)}")
      [ UNWORDED, DailySummary::NO_MODEL ]
    end
    private_class_method :word
  end
end
