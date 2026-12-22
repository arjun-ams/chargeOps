require "rails_helper"

RSpec.describe "MCP server", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  before { McpController::LIMITS.clear }

  let!(:charger) { create(:charger, identity: "KR-12") }
  let(:viewer) { create(:user) }
  let(:operator) { create(:user, :operator) }

  def token_for(user) = ApiTokens::Issue.call(user, name: "Laptop").token

  def rpc(method, params = {}, token: token_for(viewer))
    post "/mcp", params: { jsonrpc: "2.0", id: 1, method: method, params: params }.to_json,
      headers: { "Content-Type" => "application/json", "Accept" => "application/json, text/event-stream",
                 "Authorization" => ("Bearer #{token}" if token) }.compact
  end

  def body = response.parsed_body
  def tool_names = body.dig("result", "tools").pluck("name")

  def call_tool(name, arguments, token:) = rpc("tools/call", { name: name, arguments: arguments }, token: token)
  def answer = JSON.parse(body.dig("result", "content", 0, "text"))

  it "greets a client" do
    rpc("initialize", { protocolVersion: "2025-06-18", capabilities: {}, clientInfo: { name: "test", version: "1" } })

    expect(response).to have_http_status(:ok)
    expect(body.dig("result", "serverInfo", "name")).to eq("chargeops")
  end

  it "offers each role its own tools" do
    rpc("tools/list", token: token_for(viewer))
    expect(tool_names.size).to eq(6)
    expect(tool_names).not_to include("reset_charger")

    rpc("tools/list", token: token_for(operator))
    expect(tool_names).to include("reset_charger")
    schema = body.dig("result", "tools").find { |tool| tool["name"] == "charger_status" }["inputSchema"]
    expect(schema).to include("required" => [ "charger" ])
  end

  it "runs a tool as the token's user and writes the audit log" do
    call_tool("charger_status", { charger: "KR-12" }, token: token_for(viewer))

    expect(answer).to include("charger" => "KR-12")
    expect(AuditLog.where(action: "tool.used").sole).to have_attributes(user_id: viewer.id, source: "ai")
  end

  it "explains and records a viewer's refused reset" do
    call_tool("reset_charger", { charger: "KR-12", type: "Soft", reason: "stuck" }, token: token_for(viewer))

    expect(body.dig("result", "isError")).to be true
    expect(answer["error"]).to include("not allowed")
    expect(AuditLog.where(action: "tool.used").count).to eq(1)
    expect(PendingAction.count).to eq(0)
  end

  it "keeps only a hash of the token" do
    token = token_for(viewer)

    expect(ApiToken.sole.attributes.values.map(&:to_s)).not_to include(token)
    expect(ApiToken.sole.token_digest).to eq(Digest::SHA256.hexdigest(token))
  end

  it "refuses a missing, wrong, revoked or expired token" do
    revoked = token_for(viewer)
    ApiTokens::Revoke.call(ApiToken.includes(:user).last, by: viewer)
    old = token_for(viewer)

    [ nil, "co_wrong", revoked ].each do |token|
      rpc("tools/list", token: token)
      expect(response).to have_http_status(:unauthorized)
    end

    travel 91.days
    rpc("tools/list", token: old)
    expect(response).to have_http_status(:unauthorized)
  end

  it "stops after 60 requests a minute" do
    61.times { rpc("tools/list", token: nil) }

    expect(response).to have_http_status(:too_many_requests)
  end

  it "has no stream to open" do
    get "/mcp"

    expect(response).to have_http_status(:method_not_allowed)
  end

  describe "the tokens page" do
    before { sign_in viewer }

    it "shows a new token once, with the command to connect" do
      post api_tokens_path, params: { api_token: { name: "My laptop" } }

      token = response.body[/co_\h{64}/]
      expect(response.body).to include("claude mcp add", "/mcp")
      expect(ApiToken.sole.token_digest).to eq(ApiToken.digest(token))

      get api_tokens_path
      expect(response.body).to include("My laptop")
      expect(response.body).not_to include(token)
    end

    it "needs a name" do
      post api_tokens_path, params: { api_token: { name: " " } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(ApiToken.count).to eq(0)
    end

    it "lists and revokes only your own" do
      mine = ApiTokens::Issue.call(viewer, name: "Mine").record
      theirs = ApiTokens::Issue.call(operator, name: "Theirs").record

      get api_tokens_path
      expect(response.body).not_to include("Theirs")

      delete api_token_path(theirs)
      delete api_token_path(mine)

      expect(theirs.reload.revoked_at).to be_nil
      expect(mine.reload.revoked_at).to be_present
    end
  end
end
