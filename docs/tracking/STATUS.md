# Status

Updated: 2026-12-21

| | |
| --- | --- |
| Current phase | Phase 2 (Chargers come alive) |
| Last finished task | P2-04, history, session and reading tables |
| Task in progress | None |
| Task file | `tasks/P2-04-tables.md` |

## Next step

Task 5 of `docs/plans/phase-2.md`: status, authorize, start, meter values and stop.
Explain it to Arjun and wait for the OK before coding.

## Blockers

- Domain name and VPS provider, for the deploy tasks only.
- Ask about the `capybara` gem (browser tests).

Phase 1 commits are local; `origin` (public GitHub) has not been updated.

## How to run the app and tests today

`docker compose up`, then http://localhost:3100. Sample data: `docker compose run --rm web
bin/rails db:seed` (prints the sign-in password once). Tests: see AGENTS.md section 4.
Designs: open `docs/design/index.html`.
With Docker Desktop running, `bash simulator/capture.sh` (Git Bash) replays one charger visit.
Ruby and Rails are not installed on the host.
