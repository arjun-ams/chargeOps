require "rails_helper"

# One test per bug from the QA report of commit 0c31e4f.
RSpec.describe "QA fixes", type: :request do
  before { sign_in create(:user, :admin) }

  it "tells the browser to keep no copy of signed-in pages" do
    charger = create(:charger)

    post charger_password_path(charger)

    expect(response.headers["Cache-Control"]).to include("no-store")
    expect(response.body).to include('content="no-cache"', 'data-controller="secret"')
  end

  it "stops at four connectors" do
    charger = create(:charger)
    1.upto(4) { |number| create(:connector, charger:, number:) }

    post charger_connectors_path(charger)

    expect(Connector.where(charger:).count).to eq(4)
    expect(flash[:alert]).to include("4 connectors at most")
  end

  it "refuses letters in a phone number" do
    expect(build(:customer, phone: "qa2303op")).not_to be_valid
    expect(build(:customer, phone: "+91 98450 12345")).to be_valid
  end

  it "opens the address a form error leaves behind" do
    charger = create(:charger)

    get "/sites/#{charger.site_id}/chargers"
    expect(response).to redirect_to("/sites/#{charger.site_id}/chargers/new")

    get "/chargers/#{charger.id}/password"
    expect(response).to redirect_to("/chargers/#{charger.id}")
  end

  it "writes the audit log in plain words" do
    site = create(:site, name: "HSR")

    patch site_path(site), params: { site: { name: "HSR", address: site.address, tariff_attributes: { rate_rupees: "20", session_fee_rupees: "20" } } }
    get audit_logs_path

    expect(response.body).to include("Changed site HSR", "Price per kWh: ₹18.00 → ₹20.00")
    expect(response.body).not_to include("rate_paise_per_kwh", "site.updated")
  end
end
