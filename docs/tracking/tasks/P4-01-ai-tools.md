# P4-01: the seven AI tools

## 1. Goal
Plain Ruby tools with role checks. Plan: `docs/plans/P4-01-ai-tools.md`.

## 2. Done
- `BaseTool` and seven tools in `web/app/tools/`; `pending_actions` table and `PendingAction`.
- Every call is in the audit log as **AI used**.

## 3. Decisions
- Class names end in `Tool`; `tool_name` gives the MCP name.
- `reset_charger` refuses an offline charger and keeps one waiting request per charger.
- "Charges finished", kWh and revenue in `site_summary` count sessions that ended that day.

## 4. Checks
- RSpec 230, RuboCop, Brakeman clean.
- Ran the tools on the dev data with `rails runner`; a reset request sent nothing.

## 5. Problems
None.

## 6. Left to do
Next: MCP server with personal tokens.
