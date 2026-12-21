module Gateway
  # Checks a charger's ID and password against the hash Rails copied to Redis.
  class Login
    # Length of the key when it arrives as raw bytes (OCPP security profile 1).
    RAW_KEY_BYTES = 20

    def initialize(bus)
      @bus = bus
    end

    def call(charger, authorization)
      scheme, encoded = authorization.to_s.split(" ", 2)
      return false unless scheme&.casecmp?("Basic") && encoded

      user, password = encoded.unpack1("m").split(":", 2)
      return false unless user == charger && password

      hash = @bus.password_hash(charger)
      return false unless hash

      BCrypt::Password.new(hash) == as_text(password)
    end

    private

    # Rails hashed the 40-character text, so raw bytes are turned back into it.
    def as_text(password)
      password.bytesize == RAW_KEY_BYTES ? password.unpack1("H*") : password
    end
  end
end
