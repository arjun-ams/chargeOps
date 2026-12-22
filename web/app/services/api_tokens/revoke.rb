module ApiTokens
  class Revoke
    def self.call(record, by:)
      return if record.revoked_at

      ApiToken.transaction do
        record.update!(revoked_at: Time.current)
        AuditLog.record!(action: "api_token.revoked", subject: record, actor: by)
      end
    end
  end
end
