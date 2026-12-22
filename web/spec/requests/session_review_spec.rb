require "rails_helper"

RSpec.describe "Reviewing sessions", type: :request do
  let(:ravi) { create(:user, :operator, name: "Ravi") }
  let!(:session) do
    create(:charging_session, status: "completed", customer: create(:customer), review_reason: "missing_stop",
      end_wh: 5000, latest_wh: 5000, ended_at: Time.current)
  end

  def mark = post(charging_session_review_path(session))

  it "lists waiting sessions with the count and the reason" do
    sign_in create(:user)

    get charging_sessions_path

    expect(response.body).to include("Review (1)", "Check: no stop received")
  end

  it "lets an operator mark one once, and keeps the reason" do
    sign_in ravi

    2.times { mark }

    expect(session.reload).to have_attributes(reviewed_by_id: ravi.id, review_reason: "missing_stop")
    expect(AuditLog.where(action: "session.reviewed").count).to eq(1)
    get charging_session_path(session)
    expect(response.body).to include("Checked by Ravi")
    expect(response.body).not_to include("Mark as checked")

    get charging_sessions_path(state: "review")
    expect(response.body).to include("All checked")
  end

  it "does not let a viewer mark one" do
    sign_in create(:user)

    get charging_session_path(session)
    expect(response.body).to include("Needs a check")
    expect(response.body).not_to include("Mark as checked")

    mark
    expect(session.reload.reviewed_at).to be_nil
  end

  it "leaves a session with nothing to check alone" do
    session.update!(review_reason: nil)
    sign_in ravi

    mark

    expect(session.reload.reviewed_at).to be_nil
    expect(AuditLog.count).to eq(0)
  end
end
