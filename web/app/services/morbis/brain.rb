module Morbis
  # Which AI answers: Gemini, and Groq when Gemini cannot (both on their free plans).
  class Brain
    MOVE_ON = [ RubyLLM::RateLimitError, RubyLLM::ServiceUnavailableError, RubyLLM::OverloadedError,
      RubyLLM::ServerError, RubyLLM::ConnectionError ].freeze
    # After Gemini fails, go straight to Groq for a while: no waiting and no wasted requests.
    REST = 10.minutes

    # Gives the block a fresh chat. It runs a second time, on Groq, if Gemini fails.
    def self.ask
      backup = Rails.configuration.x.groq_api_key.present?

      unless backup && resting?
        begin
          return yield(gemini)
        rescue *MOVE_ON => error
          raise unless backup

          Rails.logger.warn("Gemini failed, so Groq is asked: #{error.class}: #{error.message.to_s.truncate(200)}")
          with_redis { |redis| redis.set(resting_key, "1", ex: REST.to_i) }
        end
      end
      yield(groq)
    end

    def self.resting?
      with_redis { |redis| redis.exists?(resting_key) }
    end

    # For tests.
    def self.wake
      with_redis { |redis| redis.del(resting_key) }
    end

    def self.gemini
      chat = RubyLLM.chat(model: Rails.configuration.x.morbis_model, provider: :gemini)
      chat.with_fallbacks(Rails.configuration.x.morbis_spare_model)
      chat
    end

    # Groq speaks OpenAI's language at its own address.
    def self.groq
      context = RubyLLM.context do |config|
        config.openai_api_key = Rails.configuration.x.groq_api_key
        config.openai_api_base = "https://api.groq.com/openai/v1"
        config.max_retries = 1
      end
      chat = context.chat(model: Rails.configuration.x.groq_model, provider: :openai, protocol: :chat_completions, assume_model_exists: true)
      # Groq refuses its own reasoning when it is sent back on the next call, so none is asked for.
      chat.with_provider_options(include_reasoning: false)
      chat
    end

    def self.resting_key = "morbis:gemini_resting:#{Rails.env}"

    def self.with_redis
      redis = Redis.new(url: Rails.configuration.x.redis_url, timeout: 2)
      yield redis
    ensure
      redis&.close
    end
    private_class_method :gemini, :groq, :resting_key, :with_redis
  end
end
