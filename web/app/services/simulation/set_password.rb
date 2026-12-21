module Simulation
  # Gives an existing charger the password its simulator will use.
  class SetPassword
    def self.call(identity, secret: ENV["SIM_SECRET"])
      charger = Charger.find_by!(identity: identity)
      password = ChargerKey.call(charger.identity, secret:)
      return charger if charger.authenticate(password)

      ActiveRecord::Base.transaction do
        charger.update!(password:)
        AuditLog.record!(action: "charger.password_reset", subject: charger, actor: nil, source: "system")
      end
      charger
    end
  end
end
