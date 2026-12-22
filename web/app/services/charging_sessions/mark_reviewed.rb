module ChargingSessions
  # Records that a person has checked a session. Marking it again changes nothing.
  class MarkReviewed
    def self.call(session, by:)
      session.with_lock do
        next unless session.awaiting_review?

        session.update!(reviewed_at: Time.current, reviewed_by: by)
        AuditLog.record!(action: "session.reviewed", subject: session, actor: by)
      end
    end
  end
end
