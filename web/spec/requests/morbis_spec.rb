require "rails_helper"

RSpec.describe "Ask Morbis", type: :request do
  include ActiveJob::TestHelper
  include ActionCable::TestHelper
  include ActiveSupport::Testing::TimeHelpers

  # Stands in for Gemini: keeps what it was given, runs the tool calls it was told to, then talks.
  class PretendChat
    attr_reader :instructions, :tools, :earlier, :question

    def initialize(calls: [], words: [ "KR-12 is ", "online." ], error: nil)
      @calls, @words, @error, @tools, @earlier = calls, words, error, [], []
    end

    def with_instructions(text) = @instructions = text
    def with_tools(*tools) = @tools = tools
    def with_tool_options(**) = nil
    def with_fallbacks(*) = nil
    def add_message(role:, content:) = @earlier << [ role, content ]

    def ask(question)
      @question = question
      raise @error if @error

      @calls.each { |name, inputs| tools.find { |tool| tool.name == name }.call(**inputs.symbolize_keys) }
      @words.each { |word| yield RubyLLM::Chunk.new(role: :assistant, content: word) }
    end
  end

  let!(:charger) { create(:charger, identity: "KR-12").tap { |c| create(:connector, charger: c) } }
  let(:ravi) { create(:user, :operator, name: "Ravi") }
  let(:viewer) { create(:user) }

  before do
    Morbis::History.new(ravi.id).clear
    Morbis::History.new(viewer.id).clear
    Charger.where(id: charger.id).update_all(online: true)
  end

  def pretend(**options)
    PretendChat.new(**options).tap { |chat| allow(RubyLLM).to receive(:chat).and_return(chat) }
  end

  def ask(question) = perform_enqueued_jobs(only: AskJob) { post(ask_path, params: { question: question }, as: :turbo_stream) }

  def last_answer(user) = Morbis::History.new(user.id).messages.last

  it "answers from a tool, shows a card with its source and writes the audit log" do
    pretend(calls: [ [ "charger_status", { "charger" => "KR-12" } ] ])
    sign_in ravi

    expect { ask "What is KR-12 doing?" }.to have_broadcasted_to(Morbis::Answer.stream(ravi.id)).at_least(:once)

    expect(last_answer(ravi)).to include("state" => "done", "text" => "KR-12 is online.")
    expect(last_answer(ravi)["cards"].sole).to include("source" => "KR-12", "path" => charger_path(charger))
    expect(AuditLog.where(action: "tool.used", source: "ai").count).to eq(1)

    get ask_path
    expect(response.body).to include("What is KR-12 doing?", "KR-12 is online.", "Source:")
  end

  it "gives a viewer no reset tool, and remembers the chat for the next question" do
    chat = pretend
    sign_in viewer

    ask "What is KR-12 doing?"
    expect(chat.tools.map(&:name)).not_to include("reset_charger")
    expect(chat.tools.size).to eq(6)
    expect(chat.instructions).to include("may not restart chargers")

    chat = pretend
    ask "Restart it."
    expect(chat.question).to eq("Restart it.")
    expect(chat.earlier).to eq([ [ :user, "What is KR-12 doing?" ], [ :assistant, "KR-12 is online." ] ])
  end

  it "only asks for approval when a reset is wanted" do
    pretend(calls: [ [ "reset_charger", { "charger" => "KR-12", "type" => "Soft", "reason" => "Stuck" } ] ])
    sign_in ravi

    ask "Restart KR-12"

    expect(PendingAction.sole).to have_attributes(status: "pending", requested_by_id: ravi.id)
    expect(Command.count).to eq(0)
  end

  it "says when the free limit is used up and offers to try again" do
    pretend(error: RubyLLM::RateLimitError.new("quota"))
    sign_in ravi

    ask "What is KR-12 doing?"

    expect(last_answer(ravi)).to include("state" => "failed")
    get ask_path
    expect(response.body).to include("free AI limit", "Try again")
  end

  it "says when the model is busy, and when an answer never came" do
    pretend(error: RubyLLM::ServiceUnavailableError.new("high demand"))
    sign_in ravi
    ask "What is KR-12 doing?"
    expect(last_answer(ravi)["text"]).to include("very busy")

    post ask_path, params: { question: "Again" }, as: :turbo_stream
    travel 3.minutes
    expect(last_answer(ravi)).to include("state" => "failed", "text" => "No answer arrived.")
  end

  it "takes one question at a time and can start again" do
    sign_in ravi
    post ask_path, params: { question: "First" }, as: :turbo_stream
    post ask_path, params: { question: "Second" }

    expect(flash[:alert]).to eq("Wait for the answer to your last question.")
    expect(Morbis::History.new(ravi.id).messages.size).to eq(2)

    delete ask_path
    expect(Morbis::History.new(ravi.id).messages).to be_empty
  end

  it "starts a new chat for a question from the Home bar" do
    pretend
    sign_in ravi
    ask "Old question"

    get ask_path(question: "New question")
    expect(response.body).not_to include("Old question")
    expect(response.body).to include('name="fresh"')

    post ask_path, params: { question: "New question", fresh: 1 }, as: :turbo_stream
    expect(Morbis::History.new(ravi.id).messages.map { |message| message["text"] }).to eq([ "New question", "" ])
  end

  it "passes our tools to RubyLLM with their schemas" do
    schema = Morbis::ToolAdapter.schema(ListChargersTool)
    expect(schema.dig("properties", "site", "type")).to eq([ "string", "null" ])
    expect(Morbis::ToolAdapter.schema(ChargerStatusTool).dig("properties", "charger", "type")).to eq("string")

    tools = Morbis::ToolAdapter.for(ravi, before: ->(*) { }, after: ->(*) { })
    status = tools.find { |tool| tool.name == "charger_status" }

    expect(tools.size).to eq(7)
    expect(status.parameters_schema.to_h.deep_stringify_keys.dig("properties", "charger")).to be_present
    expect(JSON.parse(status.call(charger: "KR-12"))).to include("charger" => "KR-12")
  end
end
