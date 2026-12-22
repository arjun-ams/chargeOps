# P3-06: review list

## 1. Goal
A list of sessions to check. Plan: `docs/plans/P3-06-review-list.md`.

## 2. Done
- `reviewed_at`, `reviewed_by_id` on `charging_sessions` (DATABASE_DESIGN updated).
- **Review (n)** on Sessions, reasons on rows, **Mark as checked**, audit entry.

## 3. Decisions
- A late stop that changes the end reading clears the check.
- "Needs a check" now means waiting, not ever flagged.

## 4. Checks
- RSpec 218, RuboCop, Brakeman clean.
- Built-in browser: marked one as Admin, count went 46 to 45.

## 5. Problems
Restarting the consumer makes the gateway drop chargers after the reply timeout; the pretend
fleet then never sends its stop. Seen on session 557; likely the cause of many flagged ones.

## 6. Left to do
Phase 3 "Done when" test.
