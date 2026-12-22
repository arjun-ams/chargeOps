# P5-demo: demo script and demo data

## 1. Goal
Arjun shows the app to a product manager.

## 2. Plan
`docs/plans/P5-demo.md`.

## 3. Done
`docs/DEMO.md`, `simulator/demo.sh` (start, fresh, fault, clear, stop), `web/db/demo.rb`
(two weeks of history), `Morbis::Plain` (strips AI formatting marks).

## 4. Decisions
A separate Compose project, `chargeops-demo`, so everyday data is never touched.

## 5. Checks
RSpec 306 examples, 0 failures. RuboCop clean. Demo copy loaded 921 sessions and bills.
Seen in the browser: Home, Chargers, Sessions, review list, live session, stop charge and bill,
audit log, and the fault on Home.

## 6. Problems
The Groq key in `.env` was refused (401) at first; Arjun fixed it. Containers must be recreated to see
a new `.env` value.

## 7. Left to do
Nothing. Then rehearsed: briefing, offline and revenue questions, Explain this, restart approval
(accepted by the charger) and the viewer refusal.
