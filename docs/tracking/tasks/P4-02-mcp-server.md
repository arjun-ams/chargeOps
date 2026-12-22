# P4-02: MCP server and personal tokens

## 1. Goal
Outside AI apps use the tools as one user. Plan: `docs/plans/P4-02-mcp-server.md`.

## 2. Done
- Gem `mcp` 1.14.0; `api_tokens` table; `ApiTokens::Issue/Authenticate/Revoke`.
- `POST /mcp` (`McpController`, `Mcp::Server`); **AI access** page from Home.

## 3. Decisions
- `tools/list` shows only the role's tools; a call to another one is refused and logged.
- The gem's argument check is off; the tools check and log bad input themselves.
- Rate limit is per address, counted in the web process's memory.
- On a server, set `MCP_HOSTS` to the domain, or `/mcp` refuses requests.

## 4. Checks
- RSpec 248, RuboCop, Brakeman, bundler-audit clean.
- Real requests to localhost:3100/mcp with a viewer token: greet, list (6 tools), call, refused
  reset, wrong and revoked token get 401. Test tokens revoked.

## 5. Problems
None.

## 6. Left to do
Arjun connects Claude Code with their own token (then tick the BUILD_PLAN line). MCP Inspector
not tried. Next: approval cards.
