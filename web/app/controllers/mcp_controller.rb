# The door for outside AI apps. No cookie and no page: a personal token on every request.
class McpController < ActionController::API
  # One web process, so counting in memory is enough. Move to a shared store if that changes.
  LIMITS = ActiveSupport::Cache::MemoryStore.new

  # Counts each address, before any token is looked up.
  rate_limit to: 60, within: 1.minute, store: LIMITS, with: -> { head :too_many_requests }

  def create
    user = ApiTokens::Authenticate.call(request.authorization)
    return refuse unless user

    server = Mcp::Server.for(user, listing: request.request_parameters["method"] != "tools/call")
    transport = MCP::Server::Transports::StreamableHTTPTransport.new(server, stateless: true,
      enable_json_response: true, allowed_hosts: Rails.application.config.x.mcp_hosts)
    request.body.rewind
    status, headers, body = transport.handle_request(request)

    headers.each { |name, value| response.set_header(name, value) }
    render body: body.to_a.join, status: status
  end

  private

  def refuse
    response.set_header("WWW-Authenticate", "Bearer")
    render json: { error: "A valid ChargeOps token is needed." }, status: :unauthorized
  end
end
