module Ocpp
  # Reads charger messages one at a time, in order: save, reply, then mark as done.
  class Consumer
    STREAM = "ocpp:inbound"
    RESULTS = "ocpp:results"
    # Answers to our commands are looked at first, so chatter cannot hold them back.
    STREAMS = [ RESULTS, STREAM ].freeze
    GROUP = "rails"
    TRIES = "ocpp:tries"
    MAX_TRIES = 3
    REPLY_SECONDS = 60

    # The database being away says nothing about the message, so it is not counted as a try.
    OUTAGES = [ ActiveRecord::ConnectionNotEstablished, ActiveRecord::ConnectionFailed, PG::ConnectionBad, PG::UnableToSend ].freeze

    def initialize(redis: Redis.new(url: Rails.configuration.x.redis_url), lock: ConsumerLock.new, block_ms: 2000, retry_delay: 1)
      @redis = redis
      @lock = lock
      @block_ms = block_ms
      @retry_delay = retry_delay
      @stopping = false
    end

    def run
      Rails.logger.info("Consumer started")
      until @stopping
        begin
          if @lock.acquire
            step
          else
            sleep @retry_delay
          end
        rescue Redis::BaseError, *OUTAGES => error
          Rails.logger.error("Consumer waiting: #{error.class}: #{error.message}")
          sleep @retry_delay
        end
      end
    ensure
      @lock.release
    end

    # Finishes the current message first.
    def stop
      @stopping = true
    end

    # Handles one entry. Returns false when there was none.
    def step
      stream, id, fields = unfinished_entry || new_entry
      return false unless id

      process(stream, id, fields)
      true
    rescue Redis::CommandError => error
      # Redis lost the groups, for example after being emptied.
      raise unless error.message.start_with?("NOGROUP")

      create_groups
      false
    end

    private

    # What was read but not finished, such as after a crash, comes before anything new.
    def unfinished_entry = read("0")

    def new_entry = read(">", block: @block_ms)

    def read(from, block: nil)
      found = @redis.xreadgroup(GROUP, GROUP, STREAMS, STREAMS.map { from }, count: 1, block: block)
      STREAMS.each do |stream|
        entry = found.fetch(stream, []).first
        return [ stream, *entry ] if entry
      end
      nil
    end

    def create_groups
      STREAMS.each do |stream|
        @redis.xgroup(:create, stream, GROUP, "0", mkstream: true)
      rescue Redis::CommandError => error
        raise unless error.message.start_with?("BUSYGROUP")
      end
    end

    def process(stream, id, fields)
      # Trimmed from the stream while still unfinished: nothing is left to handle.
      return done(stream, id) if fields.blank?

      changed = nil
      Rails.application.executor.wrap do
        if stream == RESULTS
          changed = Commands::Answer.call(fields)
        else
          message = Message.from(fields)
          frame = Dispatcher.call(message) { |charger| changed = charger.id }
          reply(message, frame) if frame
        end
      end
      done(stream, id)
      # After the reply and the mark, so a screen never delays a charger.
      Network::Broadcast.call(changed) if changed
    rescue Redis::BaseError, *OUTAGES
      raise
    rescue StandardError => error
      failed(stream, id, fields, error)
    end

    def reply(message, frame)
      key = "ocpp:reply:#{message.charger}:#{message.connection_id}:#{message.message_id}"
      @redis.set(key, JSON.generate(frame), ex: REPLY_SECONDS)
    end

    def failed(stream, id, fields, error)
      tries = @redis.hincrby(TRIES, tries_key(stream, id), 1)
      Rails.logger.error("OCPP #{fields['action'].presence || fields['type']} from #{fields['charger']} failed " \
                         "(try #{tries}): #{error.class}: #{error.message}")
      return sleep(@retry_delay) if tries < MAX_TRIES

      set_aside(tries_key(stream, id), fields, error)
      done(stream, id)
    end

    def set_aside(id, fields, error)
      Rails.application.executor.wrap do
        FailedMessage.create_or_find_by!(stream_entry_id: id) do |failed_message|
          failed_message.charger_identity = fields["charger"].presence || "unknown"
          failed_message.action = fields["action"].presence || fields["type"].presence || "unknown"
          failed_message.payload = fields
          failed_message.error = "#{error.class}: #{error.message}"
        end
      end
      return unless fields["type"] == "call"

      message = Message.from(fields.merge("payload" => ""))
      reply(message, [ Dispatcher::ERROR, message.message_id, "InternalError", "Could not be handled", {} ])
    end

    # Both streams number their entries the same way, so one is marked apart.
    def tries_key(stream, id) = stream == RESULTS ? "results:#{id}" : id

    def done(stream, id)
      @redis.xack(stream, GROUP, id)
      @redis.hdel(TRIES, tries_key(stream, id))
    end
  end
end
