# P3-04: bills

## 1. Goal
One bill for every finished charge. Plan: `docs/plans/P3-04-bills.md`.

## 2. Done
- `bills` table and `Bill`; `Billing::CreateBill`, called where a session closes.
- `bin/rails billing:backfill` (run on the dev database: 457 added, then 0).
- Bill card on the session page, Bill column in the charger page's recent sessions.

## 3. Decisions
- A late real stop updates the same bill. If that stop reads lower than the start, the
  earlier bill stays and the session is marked for a check.

## 4. Checks
- RSpec 203, RuboCop, Brakeman clean.
- Built-in browser: stopped a charge and the bill appeared without a refresh.

## 5. Problems
None.

## 6. Left to do
Next: session list and customer history.
