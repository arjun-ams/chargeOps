require "rails_helper"

# The rules must hold even if the Rails checks are skipped.
RSpec.describe "Database rules" do
  it "refuses a card code with small letters" do
    tag = create(:id_tag)

    expect { IdTag.where(id: tag.id).update_all("code = 'abc'") }.to raise_error(ActiveRecord::StatementInvalid)
  end

  it "refuses an unknown charger status" do
    charger = create(:charger)

    expect { charger.update_column(:status, "Chargng") }.to raise_error(ActiveRecord::StatementInvalid)
  end

  it "refuses a second price for one site" do
    site = create(:site)

    expect { Tariff.insert!({ site_id: site.id, rate_paise_per_kwh: 1, session_fee_paise: 0 }) }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "refuses an unknown role" do
    user = create(:user)

    expect { user.update_column(:role, "owner") }.to raise_error(ActiveRecord::StatementInvalid)
  end

  describe "charging sessions and readings" do
    # Skips the Rails checks, so only Postgres can refuse.
    def copy_of(record, **changes)
      record.class.insert!(record.attributes.except("id").merge(changes.stringify_keys))
    end

    let(:session) { create(:charging_session) }

    it "refuses the same start twice" do
      session.update!(status: "completed")

      expect { copy_of(session) }.to raise_error(ActiveRecord::RecordNotUnique)
    end

    it "refuses a second active session on one plug" do
      expect { copy_of(session, id_tag_code: "OTHER") }.to raise_error(ActiveRecord::RecordNotUnique)
    end

    it "allows a new session once the old one has finished" do
      session.update!(status: "completed")

      expect { copy_of(session, id_tag_code: "OTHER") }.not_to raise_error
    end

    it "refuses an unknown status" do
      expect { session.update_column(:status, "paused") }.to raise_error(ActiveRecord::StatementInvalid)
    end

    it "refuses a session for a plug that does not exist" do
      expect { session.update_column(:connector_id, 0) }.to raise_error(ActiveRecord::InvalidForeignKey)
    end

    it "refuses the same reading twice" do
      reading = MeterValue.create!(charging_session: session, measured_at: Time.current, energy_wh: 1100)

      expect { copy_of(reading) }.to raise_error(ActiveRecord::RecordNotUnique)
    end
  end

  it "refuses an unknown kind of charger event" do
    event = ChargerEvent.create!(charger: create(:charger), kind: "boot", occurred_at: Time.current)

    expect { event.update_column(:kind, "reboot") }.to raise_error(ActiveRecord::StatementInvalid)
  end

  it "never changes an audit row" do
    log = create(:audit_log)

    expect { log.update!(action: "other") }.to raise_error(ActiveRecord::ReadOnlyRecord)
  end
end
