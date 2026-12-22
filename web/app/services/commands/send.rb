module Commands
  # Saves a command as Sending and puts it on the stream the gateway reads. Never waits.
  class Send
    FREE = %w[ Available Preparing ].freeze

    # "charger" must have its connectors loaded.
    def self.call(charger:, user:, kind:, connector_id: nil, id_tag_id: nil, reset_type: nil, source: "console")
      new(charger, user, kind.to_s, source).call(connector_id, id_tag_id, reset_type)
    end

    def initialize(charger, user, kind, source)
      @source = source
      @charger = charger
      @user = user
      @kind = kind
    end

    def call(connector_id, id_tag_id, reset_type)
      raise NotPossible, "That is not a command." unless Command::KINDS.key?(@kind)
      raise NotPossible, "#{@charger.identity} is offline, so nothing can be sent to it." unless @charger.online?

      connector = @charger.connectors.find { |plug| plug.id == connector_id.to_i }
      raise NotPossible, "Choose a plug." if connector.nil? && @kind != "reset"

      session = ChargingSession.find_by(connector_id: connector.id, status: "active") if @kind == "remote_stop"
      command = save(connector, session, payload(connector, session, id_tag_id, reset_type))
      publish(command)
      ExpireCommandsJob.set(wait_until: command.expires_at).perform_later
      Network::Broadcast.call(@charger.id)
      command
    end

    private

    def payload(connector, session, id_tag_id, reset_type)
      case @kind
      when "remote_start"
        raise NotPossible, "Plug #{connector.number} is not free." unless FREE.include?(connector.status)

        tag = IdTag.find_by(id: id_tag_id, status: "active")
        raise NotPossible, "Choose a customer's card that is not blocked." unless tag

        { "connectorId" => connector.number, "idTag" => tag.code }
      when "remote_stop"
        raise NotPossible, "Plug #{connector.number} has no charge to stop." unless session

        { "transactionId" => session.id }
      when "unlock_connector"
        { "connectorId" => connector.number }
      else
        { "type" => reset_type == "Hard" ? "Hard" : "Soft" }
      end
    end

    def save(connector, session, payload)
      Command.transaction do
        # Locked, so a double click cannot send the same thing twice.
        Charger.where(id: @charger.id).lock.pick(:id)
        waiting = Command.where(charger_id: @charger.id, kind: @kind, status: "sending", expires_at: Time.current..)
        waiting = waiting.where(connector_id: connector.id) if connector && @kind != "reset"
        raise NotPossible, "That command is already being sent." if waiting.exists?

        command = Command.create!(charger: @charger, connector: (connector unless @kind == "reset"), charging_session: session,
          requested_by: @user, source: @source, kind: @kind, payload: payload, message_id: SecureRandom.uuid, expires_at: Command::TIMEOUT.from_now)
        AuditLog.record!(action: "command.sent", subject: command, actor: @user, source: @source, details: payload)
        command
      end
    end

    # If Redis is away the command simply times out. It is never retried by itself.
    def publish(command)
      redis = Redis.new(url: Rails.configuration.x.redis_url, timeout: 1)
      redis.xadd(STREAM, { "charger" => @charger.identity, "msg_id" => command.message_id, "action" => command.action,
        "payload" => JSON.generate(command.payload), "expires_at" => command.expires_at.utc.iso8601(3) }, maxlen: 10_000, approximate: true)
    rescue Redis::BaseError => error
      Rails.logger.error("Command #{command.id} for #{@charger.identity} could not be queued: #{error.message}")
    ensure
      redis&.close
    end
  end
end
