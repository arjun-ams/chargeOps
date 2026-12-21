# Status

Updated: 2026-12-21

| | |
| --- | --- |
| Current phase | Phase 1 (Foundation): built, waiting for Arjun's OK |
| Last finished task | P1-01, Phase 1 |
| Task in progress | None |
| Task file | `tasks/P1-01-foundation.md` |

## Next step

Phase 2. Plan is in `docs/plans/phase-2.md`, waiting for Arjun's OK. Discuss each task before
coding it.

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
