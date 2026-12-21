# Status

Updated: 2026-12-21

| | |
| --- | --- |
| Current phase | Phase 0 (Design and setup): in progress |
| Last finished task | P0-05, GitHub Actions, first run passed |
| Task in progress | None |
| Task file | `tasks/P0-05-github-actions.md` |

## Next step

"Deploy the empty Rails app and a tiny test gateway with Kamal" (BUILD_PLAN phase 0). Needs the
server and domain first. Write its task file before code.

## Blockers

- Domain name and VPS provider, needed for the deploy tasks.

Remote: `origin` on GitHub (`arjun-ams/chargeOps`, public). `master` is the main branch.

## How to run the app and tests today

`docker compose up`, then http://localhost:3100. Tests: see AGENTS.md section 4.
Designs: open `docs/design/index.html`.
With Docker Desktop running, `bash simulator/capture.sh` (Git Bash) replays one charger visit.
Ruby and Rails are not installed on the host.
