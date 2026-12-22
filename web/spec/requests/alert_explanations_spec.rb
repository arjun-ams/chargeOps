require "rails_helper"

RSpec.describe "Explain this", type: :request do
  include ActiveJob::TestHelper

  let!(:charger) { create(:charger, identity: "KR-12").tap { |c| create(:connector, charger: c) } }
  let(:viewer) { create(:user) }
  let(:history) { Morbis::History.new(viewer.id) }

  before { history.clear }

  def fault = Alerts::Open.call(kind: "fault", charger: charger, connector: Connector.find_by!(charger_id: charger.id), error_code: "GroundFailure")

  def explain(alert) = post(alert_explanation_path(alert))

  it "starts a new chat with a question written from the alert" do
    alert = fault
    history.add(role: "user", text: "Old question")
    sign_in viewer

    expect { explain(alert) }.to have_enqueued_job(AskJob)

    expect(response).to redirect_to(ask_path)
    expect(history.messages.map { |message| message["role"] }).to eq(%w[ user assistant ])
    expect(history.messages.first["text"]).to start_with("Explain the alert: KR-12 has a fault (plug 1, error GroundFailure), opened ")
  end

  it "names the session of a stuck charge" do
    session = create(:charging_session)
    alert = Alerts::Open.call(kind: "stuck_session", charger: charger, charging_session: session)

    expect(Alerts::Question.for(alert)).to include("The charge on KR-12 is not moving (session #{session.id})")
  end

  it "has a button on each charger alert, and none for the app's own delay" do
    alert = fault
    delay = Alerts::Open.call(kind: "consumer_behind")
    sign_in viewer

    get alerts_path

    expect(response.body).to include(alert_explanation_path(alert))
    expect(response.body).not_to include(alert_explanation_path(delay))

    expect { explain(delay) }.not_to have_enqueued_job(AskJob)
  end

  it "waits for the last answer before starting another" do
    alert = fault
    sign_in viewer

    explain(alert)
    expect { explain(alert) }.not_to have_enqueued_job(AskJob)

    expect(flash[:alert]).to eq("Wait for the answer to your last question.")
  end
end
