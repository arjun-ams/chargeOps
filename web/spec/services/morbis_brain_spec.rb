require "rails_helper"

RSpec.describe Morbis::Brain do
  include ActiveSupport::Testing::TimeHelpers

  let(:gemini) { double("gemini", with_fallbacks: nil) }
  let(:groq) { double("groq", with_provider_options: nil) }

  around do |example|
    key = Rails.configuration.x.groq_api_key
    Rails.configuration.x.groq_api_key = "not-a-real-key"
    example.run
  ensure
    Rails.configuration.x.groq_api_key = key
  end

  before do
    allow(RubyLLM).to receive(:chat).and_return(gemini)
    allow(RubyLLM).to receive(:context).and_return(double(chat: groq))
  end

  def used(failing: nil, error: RubyLLM::RateLimitError.new("quota"))
    seen = []
    described_class.ask do |chat|
      seen << chat
      raise error if Array(failing).include?(chat)
    end
    seen
  end

  it "asks only Gemini while it answers" do
    expect(used).to eq([ gemini ])
  end

  it "asks Groq when Gemini fails, and goes straight there for a while" do
    expect(used(failing: gemini)).to eq([ gemini, groq ])
    expect(used).to eq([ groq ])
  end

  it "gives up when both fail" do
    expect { used(failing: [ gemini, groq ]) }.to raise_error(RubyLLM::RateLimitError)
  end

  it "does not switch for a rejected key" do
    expect { used(failing: gemini, error: RubyLLM::UnauthorizedError.new("no")) }.to raise_error(RubyLLM::UnauthorizedError)
  end

  it "has no backup without a Groq key" do
    Rails.configuration.x.groq_api_key = nil

    expect { used(failing: gemini) }.to raise_error(RubyLLM::RateLimitError)
  end

  it "words the morning briefing on Groq when Gemini cannot" do
    allow(gemini).to receive(:with_instructions)
    allow(gemini).to receive(:ask).and_raise(RubyLLM::ServiceUnavailableError.new("busy"))
    allow(groq).to receive(:with_instructions)
    allow(groq).to receive(:ask).and_return(double(content: "All quiet.", model_id: "openai/gpt-oss-120b"))

    summary = Briefings::Write.call(Date.new(2026, 12, 23))

    expect(summary).to have_attributes(body: "All quiet.", llm_model: "openai/gpt-oss-120b")
  end
end
