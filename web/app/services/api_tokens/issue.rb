module ApiTokens
  # Makes a token. The second value is the only time the real token exists outside the user's app.
  class Issue
    Result = Data.define(:record, :token)

    def self.call(user, name:)
      token = "co_#{SecureRandom.hex(32)}"
      record = user.api_tokens.new(name: name.to_s.strip, token_digest: ApiToken.digest(token), expires_at: ApiToken::LIFETIME.from_now)

      ApiToken.transaction do
        AuditLog.record!(action: "api_token.created", subject: record, actor: user) if record.save
      end
      Result.new(record: record, token: (token if record.persisted?))
    end
  end
end
