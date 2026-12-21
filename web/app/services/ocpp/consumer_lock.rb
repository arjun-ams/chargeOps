module Ocpp
  # A Postgres lock that lets only one consumer run. It is held by its own connection and
  # disappears with it, so a crashed consumer never leaves it behind.
  class ConsumerLock
    KEY = 741_203

    def acquire
      return true if held?

      connection.select_value("SELECT pg_try_advisory_lock(#{KEY})")
    end

    # Checked, not remembered: a Postgres restart drops the lock.
    def held?
      connection.select_value(<<~SQL.squish).positive?
        SELECT count(*) FROM pg_locks
        WHERE locktype = 'advisory' AND objid = #{KEY} AND pid = pg_backend_pid() AND granted
      SQL
    end

    def release
      @connection&.disconnect!
      @connection = nil
    end

    private

    def connection
      @connection ||= ActiveRecord::Base.connection_db_config.new_connection
    end
  end
end
