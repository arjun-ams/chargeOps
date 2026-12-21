# P2-04: history, session and reading tables

## 1. Goal
Tables for the charger diary, sessions and readings. Plan (confirmed): `docs/plans/P2-04-tables.md`.

## 2. Done
- `charger_events`, `charging_sessions`, `meter_values` (migrations 202612221000xx), with models.
- The diary records boot, online and offline, only on real changes.

## 3. Decisions
- Handlers now take `(charger, message)`, so they know when the gateway got it.
- The nightly delete of readings older than 90 days moves to task 6 (agreed).
- Test factory: plugs are numbered per charger.

## 4. Checks
- RSpec 118, RuboCop and Brakeman clean (see commit).
- Real simulator: restart and stop wrote offline, online, boot rows as expected; no failures.

## 5. Problems
None.

## 6. Left to do
Nothing. Next is task 5, the other five handlers.
