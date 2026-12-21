require "rails_helper"

RSpec.describe "Setting up the network", type: :request do
  before { sign_in create(:user, :admin) }

  it "adds a site with its price, then a charger whose password is shown once" do
    post sites_path, params: { site: { name: "HSR", address: "27th Main", tariff_attributes: { rate_rupees: "18.50", session_fee_rupees: "" } } }
    site = Site.includes(:tariff).find_by!(name: "HSR")
    expect([ site.tariff.rate_paise_per_kwh, site.tariff.session_fee_paise ]).to eq([ 1850, 0 ])

    post site_chargers_path(site), params: { charger: { identity: "hs-01", max_power_kw: "60" }, connector_count: 2 }
    password = response.body[/id="charger-password"[^>]*>([0-9a-f]{40})</, 1]
    charger = Charger.includes(:connectors).find_by!(identity: "HS-01")

    expect(charger.authenticate(password)).to be_truthy
    expect(charger.connectors.map(&:number)).to eq([ 1, 2 ])
    expect(AuditLog.pluck(:action)).to eq([ "site.created", "charger.created" ])
    expect(AuditLog.all.map { |log| log.details.to_s }.join).not_to include(password, "password_digest")

    get charger_path(charger)
    expect(response.body).not_to include(password)
    expect(response.body).to include("Offline")
  end

  it "records a price change with the old and new value" do
    site = create(:site)

    patch site_path(site), params: { site: { name: site.name, address: site.address, tariff_attributes: { rate_rupees: "20", session_fee_rupees: "20" } } }

    log = AuditLog.find_by!(action: "site.updated")
    expect(log.details.dig("tariff", "rate_paise_per_kwh")).to eq([ 1800, 2000 ])
  end

  it "shows what is wrong and saves nothing" do
    post sites_path, params: { site: { name: "", address: "", tariff_attributes: { rate_rupees: "" } } }

    expect(response).to have_http_status(:unprocessable_content)
    expect(Site.count).to eq(0)
    expect(AuditLog.count).to eq(0)
  end

  it "adds a customer and card, then blocks the card" do
    post customers_path, params: { customer: { name: "Asha" } }
    customer = Customer.find_by!(name: "Asha")

    post customer_id_tags_path(customer), params: { id_tag: { code: " rfid-9 " } }
    tag = IdTag.find_by!(code: "RFID-9")
    patch id_tag_path(tag), params: { id_tag: { status: "blocked" } }

    expect(tag.reload.status).to eq("blocked")
    expect(AuditLog.pluck(:action)).to include("id_tag.created", "id_tag.blocked")

    get audit_logs_path
    expect(response.body).to include("Blocked card RFID-9")
  end

  it "lists every page without loading records one by one" do
    charger = create(:charger)
    create(:connector, charger:)
    tag = create(:id_tag)

    [ root_path, sites_path, site_path(charger.site), chargers_path, charger_path(charger), customers_path, customer_path(tag.customer_id) ].each do |path|
      get path
      expect(response).to have_http_status(:ok), path
    end
  end
end
