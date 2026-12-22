# Status

Updated: 2026-12-21

| | |
| --- | --- |
| Current phase | Phase 2 (Chargers come alive) |
| Last finished task | P2-07, live screens |
| Task in progress | None |
| Task file | `tasks/P2-07-live-screens.md` |

## Next step

Task 8 of `docs/plans/phase-2.md`: 20 chargers, remaining tests, browser tests (need OK for a
gem), then the phase's "Done when" check. Explain it to Arjun and wait before coding.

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
