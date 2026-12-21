# Status

Updated: 2026-12-21

| | |
| --- | --- |
| Current phase | Phase 0 (Design and setup): in progress |
| Last finished task | P0-01, run a simulator and read the raw messages |
| Task in progress | P0-02, screen designs: built, waiting for review |
| Task file | `tasks/P0-02-screen-designs.md` |

## Next step

Arjun reviews `docs/design/index.html`. Apply changes, tick P0-02 in BUILD_PLAN, then start
P0-03 (Tailwind theme from `docs/design/theme.css`).

## Blockers

- Review of the screen designs.
- Domain name and VPS provider (needed for the deploy tasks in phase 0).
- Branch `p0-02-screen-designs` is not merged into `master`. There is no remote.

## How to run the app and tests today

There is no app and there are no tests yet.
With Docker Desktop running, `bash simulator/capture.sh` (Git Bash) replays one charger visit.
Ruby and Rails are not installed on the host.
