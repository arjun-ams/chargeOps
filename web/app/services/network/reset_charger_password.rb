module Network
  class ResetChargerPassword
    def self.call(charger)
      password = SecureRandom.hex(20)
      ActiveRecord::Base.transaction do
        charger.update!(password:)
        AuditLog.record!(action: "charger.password_reset", subject: charger, details: { identity: charger.identity })
      end
      password
    end
  end
end
