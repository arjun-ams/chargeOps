# Status

Updated: 2026-12-21

| | |
| --- | --- |
| Current phase | Phase 0 (Design and setup): in progress |
| Last finished task | P0-03, Tailwind theme |
| Task in progress | None |
| Task file | `tasks/P0-03-tailwind-theme.md` |

## Next step

P0-04: create `web/`, `gateway/` and `simulator/` so one `docker compose up` starts them. Move
`docs/design/tailwind.css` into the app. Create `tasks/P0-04-repo-and-compose.md` first.

## Blockers

- Domain name and VPS provider (needed for the deploy tasks in phase 0).
- Branch `p0-03-tailwind-theme` is not merged into `master`. There is no remote.

## How to run the app and tests today

There is no app and there are no tests yet. Open `docs/design/index.html` for the designs.
With Docker Desktop running, `bash simulator/capture.sh` (Git Bash) replays one charger visit.
Ruby and Rails are not installed on the host.
