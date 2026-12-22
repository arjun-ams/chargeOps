# P3-05: session list and customer history

## 1. Goal
Find any charge. Plan: `docs/plans/P3-05-session-list.md`.

## 2. Done
- `/charging_sessions` with state and charger filters, and **Sessions** in the menu.
- `ChargingSessions::Search`, `Billing::CustomerTotals`, `SessionListComponent`.
- Customer page: billed totals and history. `.table-cards` turns rows into cards on a phone.

## 3. Decisions
- Pages go by session id, 50 at a time, like the audit log.

## 4. Checks
- RSpec 210, RuboCop, Brakeman clean.
- Built-in browser: desktop list, phone width, dark customer page, Older sessions.

## 5. Problems
Eight menu items are tight on a phone; labels are 9px up to 400px wide.

## 6. Left to do
Next: review list for sessions that never got a stop.
