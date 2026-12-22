require "rails_helper"

RSpec.describe "Briefing on Home", type: :request do
  it "shows today's briefing with its numbers to a viewer, and nothing without one" do
    sign_in create(:user)
    get root_path
    expect(response.body).not_to include("Morning briefing")

    DailySummary.create!(day: Time.zone.today, body: "KR-12 dropped often.", llm_model: "test-model",
      stats: { "faults" => 2, "offline_drops" => 13, "stuck_charges" => 0, "charges_finished" => 41, "kwh_billed" => 500.5, "revenue" => "₹9,000.00" })
    get root_path

    expect(response.body).to include("Morning briefing", "KR-12 dropped often.", "Offline drops", "₹9,000.00")
  end
end
