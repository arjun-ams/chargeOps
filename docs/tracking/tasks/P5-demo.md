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
The Groq key in `.env` is refused (401) and Gemini's daily limit is used up, so the AI did not answer.

## 7. Left to do
Arjun to fix the key. Then rehearse Morbis, Explain this, the approval card, the viewer refusal
and the briefing wording.
