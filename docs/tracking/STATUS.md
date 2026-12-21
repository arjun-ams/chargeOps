# Status

Updated: 2026-12-21

| | |
| --- | --- |
| Current phase | Phase 0 (Design and setup): in progress |
| Last finished task | P0-01, run a simulator and read the raw messages |
| Task in progress | None |
| Task file | `tasks/P0-01-ocpp-simulator.md` |

## Next step

P0-02: "Design six screens: home, charger, live session, alerts, Ask bar, and home on a phone".
Create `tasks/P0-02-screen-designs.md` and write Goal and Plan first.

## Blockers

- None for P0-02.
- Domain name and VPS provider (needed for the deploy tasks in phase 0).
- Branch `p0-01-ocpp-simulator` is not merged into `master`. There is no remote, so no PR.

## How to run the app and tests today

There is no app and there are no tests yet.
With Docker Desktop running, `bash simulator/capture.sh` (Git Bash) replays one charger visit.
Ruby and Rails are not installed on the host.
