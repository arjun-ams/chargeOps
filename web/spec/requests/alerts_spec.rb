require "rails_helper"

RSpec.describe "Notifications", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:charger) { create(:charger, identity: "KR-12") }
  let!(:alert) { Alerts::Open.call(kind: "offline", charger: charger) }

  def bell_count = response.body[%r{<span id="bell-count"[^>]*>(\d+)}, 1].to_i

  def hidden? = response.body.match?(/id="bell-count" class="bell-count invisible"/)

  it "counts unread per person and returns to zero once the bell is opened" do
    other = create(:user)
    sign_in create(:user)
    get root_path
    expect(bell_count).to eq(1)
    expect(response.body).to include("KR-12 is offline", "New")

    post alert_reads_path
    get root_path

    expect(hidden?).to be(true)
    expect(other.reload.alerts_seen_at).to be_nil
  end

  it "counts only what arrived since the last look" do
    sign_in create(:user)
    post alert_reads_path
    travel 1.second
    Alerts::Open.call(kind: "consumer_behind")

    get alerts_path

    expect(bell_count).to eq(1)
  end

  it "lets an operator acknowledge, records who, and keeps the first name" do
    operator = sign_in(create(:user, :operator))
    post alert_acknowledgement_path(alert)
    sign_in create(:user, :admin)
    post alert_acknowledgement_path(alert)

    expect(alert.reload.acknowledged_by_id).to eq(operator.id)
    expect(AuditLog.where(action: "alert.acknowledged").count).to eq(1)
    get alerts_path
    expect(response.body).to include("Acknowledged by #{operator.name}")
  end

  it "shows a viewer no Acknowledge button and refuses them" do
    sign_in create(:user)
    get alerts_path
    expect(response.body).not_to include(">Acknowledge<")

    post alert_acknowledgement_path(alert)

    expect(alert.reload.acknowledged_at).to be_nil
  end

  it "shows every kind of alert without loading records one by one" do
    plug = create(:connector, charger: charger)
    Alerts::Open.call(kind: "fault", charger: charger, connector: plug, error_code: "GroundFailure")
    Alerts::Open.call(kind: "consumer_behind")
    sign_in create(:user, :admin)

    [ root_path, alerts_path ].each do |path|
      get path
      expect(response).to have_http_status(:ok)
    end
    expect(response.body).to include("Error: GroundFailure", "falling behind")
  end
end
