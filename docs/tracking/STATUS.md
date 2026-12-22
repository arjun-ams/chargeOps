# Status

Updated: 2026-12-22

| | |
| --- | --- |
| Current phase | Phase 5, only P5-03 (Arjun). Phase 4 not signed off |
| Last finished task | Demo script and demo data (AI not rehearsed: Groq key refused) |
| Task in progress | None |
| Task file | `tasks/P5-demo.md` |

## Next step

Wait for Arjun to pick the next task.

Phase 4's "Done when": the in-app half passed on Groq (22 Dec). The Claude half needs Arjun to
connect Claude Code to the MCP server and ask the same question; then wait for Arjun's OK.
The 20 test questions are skipped for now; still needed before a release (AGENTS.md section 8).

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
