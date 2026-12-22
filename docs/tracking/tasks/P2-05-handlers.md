# P2-05: the other five handlers

## 1. Goal
A full charge is recorded. Plan (confirmed): `docs/plans/P2-05-handlers.md`.

## 2. Done
- Handlers: StatusNotification, Authorize, StartTransaction, MeterValues, StopTransaction.
- `Ocpp::CardCheck`, `Ocpp::SessionLookup`, `ChargingSessions::CloseUnfinished`.
- `simulator/visit.sh [card]` plays one charge.

## 3. Decisions
- `review_reason` values: `missing_stop`, `meter_went_backwards`.
- A late stop replaces the estimate for a missing stop and keeps the mark (agreed).
- A start older than the plug's active session does not close it; it ends up in `failed_messages`.
- `NoError` is stored as no error code.
- Readings with no open charge, or for another charger's session, are logged and ignored.

## 4. Checks
- RSpec 137, RuboCop and Brakeman clean.
- Two visits on the real simulator: sessions completed (10000 to 17000 Wh), three readings on the
  first, status diary written, no failed messages.

## 5. Problems
None.

## 6. Left to do
Nothing. Next is task 6, the offline check and the 90-day clean-up.
