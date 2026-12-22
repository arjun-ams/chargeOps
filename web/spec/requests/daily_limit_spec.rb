require "rails_helper"

RSpec.describe "Daily AI limit", type: :request do
  include ActiveJob::TestHelper
  include ActiveSupport::Testing::TimeHelpers

  let(:ravi) { create(:user, :operator) }
  let(:asha) { create(:user, :operator) }
  let(:history) { Morbis::History.new(ravi.id) }

  around do |example|
    limits = [ Rails.configuration.x.morbis_user_limit, Rails.configuration.x.morbis_daily_limit ]
    Rails.configuration.x.morbis_user_limit, Rails.configuration.x.morbis_daily_limit = 2, 3
    travel_to(Time.zone.local(2026, 12, 23, 22, 0)) { example.run }
  ensure
    Rails.configuration.x.morbis_user_limit, Rails.configuration.x.morbis_daily_limit = limits
  end

  before { [ ravi, asha ].each { |user| Morbis::History.new(user.id).clear } }

  def ask(question = "Hello") = post(ask_path, params: { question: question, fresh: 1 }, as: :turbo_stream)

  it "stops one person at their limit, keeps their chat and queues nothing" do
    sign_in ravi
    ask("First")
    ask("Second")
    expect(response.body).to include("0 of 2 questions left today")

    expect { ask("Third") }.not_to have_enqueued_job(AskJob)

    expect(flash[:alert]).to start_with("You have used today's questions")
    expect(history.messages.first["text"]).to eq("Second")
  end

  it "stops everyone at the shared limit, and starts again at midnight" do
    sign_in ravi
    2.times { ask }
    sign_in asha
    ask
    expect { ask }.not_to have_enqueued_job(AskJob)
    expect(flash[:alert]).to start_with("Morbis has reached today's limit")

    travel_to Time.zone.local(2026, 12, 24, 0, 1)
    sign_in asha
    expect { ask }.to have_enqueued_job(AskJob)
  end

  it "counts Explain this as a question" do
    charger = create(:charger)
    alert = Alerts::Open.call(kind: "offline", charger: charger)
    sign_in ravi
    ask
    ask

    history.clear # as if both had been answered

    expect { post alert_explanation_path(alert) }.not_to have_enqueued_job(AskJob)
    expect(flash[:alert]).to start_with("You have used today's questions")
  end
end
