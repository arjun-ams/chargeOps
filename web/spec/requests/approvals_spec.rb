require "rails_helper"

RSpec.describe "Approving the AI's requests", type: :request do
  include ActiveSupport::Testing::TimeHelpers
  include ActionCable::TestHelper

  let!(:charger) { create(:charger, identity: "KR-12") }
  let(:ravi) { create(:user, :operator, name: "Ravi") }
  let(:viewer) { create(:user) }

  before { Charger.where(id: charger.id).update_all(online: true) }

  def ask
    result = ResetChargerTool.call(user: ravi, inputs: { charger: "KR-12", type: "Soft", reason: "Stuck in Faulted" })
    PendingAction.find(result[:request_id])
  end

  def approve(action) = post(pending_action_approval_path(action))
  def decline(action) = post(pending_action_decline_path(action))

  it "pushes a card when the AI asks, and sends nothing" do
    expect { ask }.to have_broadcasted_to("approvals")
    expect(Command.count).to eq(0)

    sign_in ravi
    get root_path

    expect(response.body).to include("Soft restart of KR-12", "Stuck in Faulted", "Approve restart")
  end

  it "takes the card away once it is answered or has expired" do
    sign_in ravi
    [ ->(action) { approve(action) }, ->(action) { decline(action) }, ->(_) { travel 6.minutes } ].each do |ending|
      action = ask
      ending.call(action)

      [ root_path, alerts_path, ask_path ].each do |page|
        get page
        expect(response.body).not_to include("Soft restart of KR-12")
      end
    end
  end

  it "shows viewers no cards and lets them answer nothing" do
    action = ask
    sign_in viewer

    get root_path
    expect(response.body).not_to include("Approve restart")

    approve(action)
    decline(action)

    expect(action.reload.status).to eq("pending")
    expect(Command.count).to eq(0)
  end

  it "sends the restart once, as from AI, when approved" do
    action = ask
    sign_in ravi

    2.times { approve(action) }

    command = Command.sole
    expect(command).to have_attributes(kind: "reset", source: "ai", payload: { "type" => "Soft" }, requested_by_id: ravi.id)
    expect(action.reload).to have_attributes(status: "approved", command_id: command.id, approved_by_id: ravi.id)
    expect(AuditLog.where(action: "action.approved").count).to eq(1)
    expect(ActionStatusTool.call(user: viewer, inputs: { request_id: action.id })).to include(status: "approved", charger_answer: "sending")
  end

  it "sends nothing when declined, and cannot be approved afterwards" do
    action = ask
    sign_in ravi

    decline(action)
    approve(action)

    expect(action.reload.status).to eq("declined")
    expect(Command.count).to eq(0)
    expect(flash[:alert]).to eq("That request is already declined.")
  end

  it "expires after 5 minutes and refuses a late approval" do
    action = ask
    sign_in ravi

    travel 6.minutes
    approve(action)
    Actions::Expire.call

    expect(action.reload.status).to eq("expired")
    expect(Command.count).to eq(0)
    expect(AuditLog.where(action: "action.expired").sole).to have_attributes(source: "system", user_id: nil)
  end

  it "keeps waiting if the charger went offline" do
    action = ask
    Charger.where(id: charger.id).update_all(online: false)
    sign_in ravi

    approve(action)

    expect(flash[:alert]).to include("offline")
    expect(action.reload).to have_attributes(status: "pending", approved_by_id: nil)
    expect(Command.count).to eq(0)
  end
end
