# P5-03: Loading, empty and error screens (and a speed fix)

## 1. Goal
BUILD_PLAN Phase 5, "Finish every loading, empty and error screen". Plan: `docs/plans/P5-03-screens.md`.
Arjun also reported that the app was very slow.

## 2. Plan
As in the plan file, after measuring and fixing the slowness.

## 3. Done
- Speed: code reloading off unless `RELOAD_CODE=1`; no query logging; `tmp` and `log` kept in
  Docker volumes; also listening on `[::1]`; AI request time limit 30 s to 15 s.
- Waiting words on every button (`busy_controller.js` for the two that leave Turbo).
- Top loading bar after 0.1 s.
- "Live updates paused" on Ask; a lost answer says so after 2 minutes (`stale_controller.js`).
- "Today's briefing arrives at 08:00." before 08:00.
- Our own 400, 404, 406, 422 and 500 pages.

## 4. Decisions
Speed over automatic reloading: Arjun uses the app more than edits it by hand.

## 5. Checks
RSpec 303 examples, 0 failures. RuboCop 250 files, no offenses. Brakeman 0 warnings.
`/up` went from about 1.2 s to 0.02 s; the sign-in page from about 1.3 s to 0.02 to 0.04 s.
Seen in the browser: Ask (live connected, "Sending…" set) and the 404 page.

## 6. Problems
`turbo_submits_with` had been put on forms, where Turbo ignores it. It belongs on the button.
The slowness was Rails checking every file on the shared Windows folder on each request.

## 7. Left to do
Not tried by hand: the waiting words on each button, the 2 minute message, the 500 page from a real
crash (in development Rails shows its own error page instead).
