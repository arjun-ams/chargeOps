module ApiTokens
  # The user behind an "Authorization: Bearer ..." header, or nil.
  class Authenticate
    def self.call(header)
      token = header.to_s[/\ABearer (\S+)\z/, 1]
      record = token && ApiToken.includes(:user).find_by(token_digest: ApiToken.digest(token))
      return unless record&.usable?

      record.update_columns(last_used_at: Time.current)
      record.user
    end
  end
end
