# P3-03: live session page

## 1. Goal
Watch one charge live: energy, cost, power and a graph. Plan:
`docs/plans/P3-03-live-session.md`.

## 2. Done
- `/charging_sessions/:id`, opened from **Watch** on a plug or from recent sessions.
- `Billing::Amount` is the one cost sum; the bill task must use it.
- `Network::Broadcast` also redraws the pages of running and just-changed sessions.
- Graph is our own SVG with `graph_controller.js`; no chart library.

## 3. Decisions
- At most 120 points are drawn; readings are thinned evenly.
- Stop button has its own stream, so a Viewer is never sent it.

## 4. Checks
- RSpec 198, RuboCop, Brakeman clean.
- Built-in browser: WF-03 counted up with no refresh, table stayed open, pointer read-out,
  dark theme, phone width. KR-12 Stop from this page Accepted and the page showed Finished.
- Not checked: a real phone.

## 5. Problems
KR-12 (ready-made simulator) sends no readings on a remote start, so it stays at 0 kWh.

## 6. Left to do
Next: bills.
