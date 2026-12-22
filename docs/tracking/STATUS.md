# Status

Updated: 2026-12-22

| | |
| --- | --- |
| Current phase | Phase 4 (The AI layer) |
| Last finished task | P4-07, daily AI limit |
| Task in progress | None |
| Task file | `tasks/P4-07-daily-limit.md` |

## Next step

Run Phase 4's "Done when" test again: on 22 Dec it was tried twice and Gemini was too busy both
times, so it has NOT passed. True answer for KR-12 the night of 21 Dec: no faults, 2 offline drops.
The 20 test questions are skipped for now; still needed before a release (AGENTS.md section 8).
Arjun has still to try "Explain this", and the MCP server from Claude Code.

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
