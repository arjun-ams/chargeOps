# Status

Updated: 2026-12-21

| | |
| --- | --- |
| Current phase | Phase 0 (Design and setup): in progress |
| Last finished task | P0-04, web, gateway and simulator run with `docker compose up` |
| Task in progress | None |
| Task file | `tasks/P0-04-repo-and-compose.md` |

## Next step

The next unticked task in BUILD_PLAN phase 0 (CI). Write its task file first.

## Blockers

- CI needs a GitHub repository; there is no remote yet.
- Domain name and VPS provider (needed for the deploy tasks in phase 0).
- Branch `p0-04-repo-and-compose` is not merged into `master`.

## How to run the app and tests today

`docker compose up`, then http://localhost:3100. Tests: see AGENTS.md section 4.
Designs: open `docs/design/index.html`.
With Docker Desktop running, `bash simulator/capture.sh` (Git Bash) replays one charger visit.
Ruby and Rails are not installed on the host.
