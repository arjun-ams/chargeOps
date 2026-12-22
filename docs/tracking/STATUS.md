# Status

Updated: 2026-12-22

| | |
| --- | --- |
| Current phase | Phase 2 (Chargers come alive) |
| Last finished task | P2-08, 20 chargers (end of Phase 2) |
| Task in progress | None |
| Task file | `tasks/P2-08-fleet.md` |

## Next step

Phase 2 is built. Wait for Arjun's OK on its "Done when" check, then explain the first Phase 3
task before coding.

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
