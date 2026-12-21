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

  it "never changes an audit row" do
    log = create(:audit_log)

    expect { log.update!(action: "other") }.to raise_error(ActiveRecord::ReadOnlyRecord)
  end
end
