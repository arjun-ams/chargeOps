module Simulation
  # A simulated charger's password, worked out from one local secret, so no list is saved.
  # simulator/start.sh does the same sum.
  class ChargerKey
    def self.call(identity, secret: ENV["SIM_SECRET"])
      raise ArgumentError, "SIM_SECRET is not set; run bash simulator/run.sh" if secret.blank?

      OpenSSL::HMAC.hexdigest("SHA256", secret, identity)[0, 40]
    end
  end
end
