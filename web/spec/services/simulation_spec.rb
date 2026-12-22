require "rails_helper"

RSpec.describe "Simulator passwords" do
  let(:secret) { "a-test-secret" }

  it "is 40 hex characters, the same each time and different per charger" do
    key = Simulation::ChargerKey.call("KR-12", secret:)

    expect(key).to match(/\A\h{40}\z/)
    expect(Simulation::ChargerKey.call("KR-12", secret:)).to eq(key)
    expect(Simulation::ChargerKey.call("KR-13", secret:)).not_to eq(key)
  end

  it "sets the charger's password once and records it" do
    charger = create(:charger, identity: "KR-12")

    2.times { Simulation::SetPassword.call("KR-12", secret:) }

    expect(charger.reload.authenticate(Simulation::ChargerKey.call("KR-12", secret:))).to be_truthy
    expect(AuditLog.where(action: "charger.password_reset", source: "system").count).to eq(1)
  end

  it "refuses to work without a secret" do
    expect { Simulation::ChargerKey.call("KR-12", secret: "") }.to raise_error(ArgumentError)
  end

  it "prepares the sample chargers for the fleet and leaves others alone" do
    create(:connector, charger: create(:charger, identity: "KR-13", max_power_w: 30_000), number: 1)
    create(:charger, identity: "QA-2303")

    list = Simulation::PrepareFleet.call(single: "KR-12", secret:)

    expect(list).to eq([ "KR-13:1:30000" ])
    expect(Charger.find_by!(identity: "QA-2303").authenticate(Simulation::ChargerKey.call("QA-2303", secret:))).to be_falsey
  end
end
