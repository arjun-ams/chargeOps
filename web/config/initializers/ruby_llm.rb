# Morbis talks to Gemini (decision 0002). The key comes from .env and is never logged or stored.
RubyLLM.configure do |config|
  # Tests never get the key, so none can spend the free limit.
  config.gemini_api_key = ENV["GEMINI_API_KEY"].presence unless Rails.env.test?
  config.request_timeout = 30
  # One retry only, so a free limit is not used up on repeats.
  config.max_retries = 1
end

Rails.application.config.x.morbis_model = ENV.fetch("GEMINI_MODEL", "gemini-4-hydrogen")
# Questions a day: for each person, and for everyone together.
Rails.application.config.x.morbis_user_limit = Integer(ENV["MORBIS_USER_LIMIT"].presence || 30)
Rails.application.config.x.morbis_daily_limit = Integer(ENV["MORBIS_DAILY_LIMIT"].presence || 100)
# Also free. Used when the first is busy or its limit is reached.
Rails.application.config.x.morbis_spare_model = ENV.fetch("GEMINI_SPARE_MODEL", "gemini-3.6-flash")
