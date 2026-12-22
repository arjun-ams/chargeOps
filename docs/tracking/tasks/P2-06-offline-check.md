# P2-06: offline check and timed jobs

## 1. Goal
Silent chargers show offline. Plan (confirmed): `docs/plans/P2-06-offline-check.md`.

## 2. Done
- `OfflineCheckJob` (every minute), `DeleteOldReadingsJob` (03:00 IST), `config/recurring.yml`.
- `Ocpp::Backlog`, `Network::MarkSilentOffline`, `ChargingSessions::CloseAbandoned`.

## 3. Decisions
- "Behind" means the oldest unhandled message is over 10 s old, or Redis cannot be reached.
- Agreed addition to the design: an active session on a plug Available for 10 minutes, with no
  rise in energy, is closed as `missing_stop`.

## 4. Checks
- RSpec 145, RuboCop and Brakeman clean.
- Worker lists both timed jobs. Paused simulator: KR-12 offline within 110 s; unpaused: online.
- The abandoned-session rule and the nightly delete are covered by tests only.

## 5. Problems
None.

## 6. Left to do
Nothing. Next is task 7, live screens.
