# Status

Updated: 2026-12-22

| | |
| --- | --- |
| Current phase | Phase 3 (Control and billing) |
| Last finished task | P3-05, session list and customer history |
| Task in progress | None |
| Task file | `tasks/P3-05-session-list.md` |

## Next step

Phase 3: review list, then the phase's "Done when" test. Explain and wait before coding.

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
