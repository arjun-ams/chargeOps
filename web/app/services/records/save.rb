module Records
  # Saves a record and writes the audit row together: both happen or neither does.
  class Save
    def self.call(record, action:, also: nil)
      ActiveRecord::Base.transaction do
        next false unless record.save

        changed = [ record, also&.call ].compact
        details = changed.to_h { |item| [ item.model_name.singular, AuditLog.changes_in(item) ] }.reject { |_, changes| changes.empty? }
        AuditLog.record!(action:, subject: record, details:) if details.any?
        true
      end
    end
  end
end
