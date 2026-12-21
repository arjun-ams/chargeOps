# Status

Updated: 2026-12-21

| | |
| --- | --- |
| Current phase | Phase 0 (Design and setup): in progress |
| Last finished task | P0-02, screen designs, approved |
| Task in progress | None |
| Task file | `tasks/P0-02-screen-designs.md` |

## Next step

P0-03: "Save the colours, text sizes and spacing as a Tailwind theme", from
`docs/design/theme.css`. There is no Rails app yet (next task creates it), so decide where the
theme file lives. Create `tasks/P0-03-tailwind-theme.md` and write Goal and Plan first.

## Blockers

- Domain name and VPS provider (needed for the deploy tasks in phase 0).
- Branch `p0-02-screen-designs` is not merged into `master`. There is no remote.

## How to run the app and tests today

There is no app and there are no tests yet. Open `docs/design/index.html` for the designs.
With Docker Desktop running, `bash simulator/capture.sh` (Git Bash) replays one charger visit.
Ruby and Rails are not installed on the host.
