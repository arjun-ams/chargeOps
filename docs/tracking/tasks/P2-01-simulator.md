# P2-01: a simulated KR-12 with its own password

## 1. Goal
One command runs a simulated charger that logs in with its own password. Plan:
`docs/plans/phase-2.md` (confirmed by Arjun). 20 chargers come at the end of Phase 2.

## 2. Plan
1. Rails works out the password from `SIM_SECRET` and the charger ID, and stores its hash
   (development only).
2. `simulator/start.sh` works out the same password inside the simulator container.
3. `simulator/run.sh` creates the local secret, sets the password and restarts the simulator.
4. Check the password the simulator really sends.

## 3. Done
- `bash simulator/run.sh [ID]` sets that charger's password and restarts the simulator with it.
- `Simulation::ChargerKey` and `SetPassword`, task `simulator:set_password`, `simulator/start.sh`.
- Compose passes `SIM_SECRET` from a new, ignored `.env`.

## 4. Decisions
- Password: HMAC-SHA256 of the charger ID with `SIM_SECRET`, first 40 hex characters.
- Without a secret the simulator connects without a password, so `docker compose up` still works.
  The Phase 2 gateway will refuse it, so run `run.sh` once first.

## 5. Checks
- RSpec, RuboCop, Brakeman clean (see commit).
- Against the recording server: username KR-12, password sent as the decoded bytes of the key
  Rails works out. BootNotification followed.
- The running test gateway shows KR-12 connected. It does not check passwords yet (task 2).

## 6. Problems
None.

## 7. Left to do
Nothing for one charger. 20 chargers at the end of Phase 2.
