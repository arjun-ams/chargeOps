# Plan: get the app ready for a demo

Status: **confirmed by Arjun and built.** The AI parts are not yet rehearsed. The script is `docs/DEMO.md`.

## Problem with today's data
Test leftovers (3 QA sites, TEST-01, a QA charger and customer), hundreds of old alerts, over 100
sessions waiting for a check, and no history before today.

## What I will do
1. **A separate demo copy** (Docker project `chargeops-demo`) with its own database and Redis.
   Today's data stays untouched: nothing is deleted. The two cannot run at the same time.
2. **Clean sample network:** 3 sites, 20 chargers, 10 customers, the three sign-ins.
3. **Two weeks of history** from a new script, `web/db/demo.rb`: finished sessions with bills, a few
   to check, and a fault and an offline drop on KR-12 last night. It only runs in development.
4. **Morning briefing** written from that history (uses one AI request).
5. **Tidy AI answers:** remove the raw `**` and table symbols the backup AI sometimes sends.
6. **One command** to start the demo, and a rehearsal of every step of the script in the browser.

No database design change, no new gem.

## For Arjun to do
Choose the demo sign-in password when the start command asks, or reuse your local one.
