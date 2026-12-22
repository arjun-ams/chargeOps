# P4-02 plan: MCP server and personal tokens

Status: **confirmed by Arjun and built.** Trying it with Claude Code is still to do.

## Goal
An outside AI app, such as Claude Code, can use the seven tools as you, with your role.

MCP is a standard plug for AI apps: the app asks "what tools do you have?" and then uses them.

## What you will see
- **AI access** button on the Home screen (the menu is full on a phone).
- A page listing your tokens: name, made on, last used, expires.
- **New token**: you name it, and the token is shown **once**, with the command to connect.
- **Revoke**: that token stops working at once.
- Admins see only their own tokens too.

## How a request works
1. The AI app sends a request to `http://localhost:3100/mcp` with your token in a header.
2. ChargeOps hashes the token and finds your account.
3. It builds the tool list for your role. A Viewer is not offered `reset_charger`.
4. It runs the tool class from the last task, which checks the role again and writes the audit log.

## Safety
- Only a **hash** of the token is stored.
- A token lasts 90 days.
- A wrong, expired or revoked token gets "not allowed" and nothing else.
- At most 60 requests a minute for each caller.
- A reset still only creates a request that a person must approve.

## Where it is stored
One new table, `api_tokens`, exactly as in DATABASE_DESIGN.

## To build
| Part | Job |
| --- | --- |
| `ApiToken` model and `ApiTokens::Issue` | Make and check tokens |
| Tokens page and policy | Make, list, revoke your own |
| `McpController` at `/mcp` | Token login, then hand over to the gem |
| `Mcp::Server` | Turns the seven tool classes into MCP tools |

**One new gem:** `mcp`, the official Ruby one, already named in your documents.

## Rails idea
`/mcp` has no login cookie, like an API route guarded by a token guard in NestJS.

## Checks
Tests: each role's tool list, wrong, expired and revoked tokens, the token shown once, the audit
entry. On the running app: real requests to `/mcp`.

## Trying it with Claude Code
I will give you the command. You run it, because it changes your Claude settings. Using it
needs your Claude account, not the Gemini key.

## Not in this task
OAuth sign-in (so claude.ai in a browser may not connect), approval cards and the Ask bar.
