require "rails_helper"

RSpec.describe "Morning briefing" do
  include ActiveSupport::Testing::TimeHelpers

  let!(:charger) { create(:charger, identity: "KR-12") }
  let(:day) { Date.new(2026, 12, 23) }

  around { |example| travel_to(Time.zone.local(2026, 12, 23, 9, 0)) { example.run } }

  def event(kind, at, status: nil) = ChargerEvent.create!(charger: charger, kind: kind, status: status, occurred_at: at)

  def pretend(content: "All quiet.", error: nil)
    chat = double(with_fallbacks: nil, with_instructions: nil)
    allow(RubyLLM).to receive(:chat).and_return(chat)
    if error
      allow(chat).to receive(:ask).and_raise(error)
    else
      allow(chat).to receive(:ask).and_return(double(content: content, model_id: "test-model"))
    end
    chat
  end

  it "counts from the start of yesterday to 08:00 today" do
    event("offline", Time.zone.local(2026, 12, 22, 0, 0))
    event("status", Time.zone.local(2026, 12, 23, 7, 59), status: "Faulted")
    event("offline", Time.zone.local(2026, 12, 21, 23, 59))
    event("offline", Time.zone.local(2026, 12, 23, 8, 0))

    expect(Briefings::Numbers.call(day)).to include("faults" => 1, "offline_drops" => 1, "charges_finished" => 0,
      "revenue" => "₹0.00", "worst_chargers" => [ { "charger" => "KR-12", "faults" => 1, "offline_drops" => 1 } ])
  end

  it "saves the words with their numbers, once a day, in the audit log" do
    chat = pretend

    2.times { MorningBriefingJob.perform_now }

    expect(DailySummary.sole).to have_attributes(day: day, body: "All quiet.", llm_model: "test-model")
    expect(DailySummary.sole.stats).to include("faults" => 0)
    expect(AuditLog.where(action: "briefing.written", source: "system").count).to eq(1)
    expect(chat).to have_received(:ask).once
  end

  it "keeps the numbers when the AI cannot be reached" do
    pretend(error: RubyLLM::ServiceUnavailableError.new("busy"))

    MorningBriefingJob.perform_now

    expect(DailySummary.sole).to have_attributes(body: Briefings::Write::UNWORDED, llm_model: "none")
  end

  it "waits for 08:00, and catches up later in the day" do
    travel_to Time.zone.local(2026, 12, 23, 7, 59)
    expect(Briefings).not_to be_due

    travel_to Time.zone.local(2026, 12, 23, 17, 0)
    expect(Briefings).to be_due
  end
end
