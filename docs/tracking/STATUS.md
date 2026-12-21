# Status

Updated: 2026-12-21

| | |
| --- | --- |
| Current phase | Phase 0 (Design and setup): in progress |
| Last finished task | P0-04, web, gateway and simulator run with `docker compose up` |
| Task in progress | P0-05, GitHub Actions: written, not yet run on GitHub |
| Task file | `tasks/P0-05-github-actions.md` |

## Next step

With Arjun's OK: set the commit email, add the GitHub remote, push, and watch the first CI run.

## Blockers

- No GitHub repository or remote yet.
- Commits use a work-looking email address; decide before the first push.
- Domain name and VPS provider (needed for the deploy tasks in phase 0).
- Branch `p0-05-ci` is not merged into `master`.

## How to run the app and tests today

`docker compose up`, then http://localhost:3100. Tests: see AGENTS.md section 4.
Designs: open `docs/design/index.html`.
With Docker Desktop running, `bash simulator/capture.sh` (Git Bash) replays one charger visit.
Ruby and Rails are not installed on the host.
