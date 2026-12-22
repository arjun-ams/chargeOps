# Status

Updated: 2026-12-22

| | |
| --- | --- |
| Current phase | Phase 4 (The AI layer) |
| Last finished task | P4-02, MCP server |
| Task in progress | None |
| Task file | `tasks/P4-02-mcp-server.md` |

## Next step

Arjun tries the MCP server from Claude Code. Then approval cards: explain and wait.
Before the Ask bar: `GEMINI_API_KEY` in `.env` (decision 0002).

## Blockers

- Domain name and VPS provider, for the deploy tasks only.
- No browser tests: Arjun declined the testing gems (2026-12-22).

Phase 1 commits are local; `origin` (public GitHub) has not been updated.

## How to run the app and tests today

`docker compose up`, then http://localhost:3100. Sample data: `docker compose run --rm web
bin/rails db:seed` (prints the sign-in password once). Tests: see AGENTS.md section 4.
Designs: open `docs/design/index.html`.
With Docker Desktop running, `bash simulator/capture.sh` (Git Bash) replays one charger visit.
Ruby and Rails are not installed on the host.
