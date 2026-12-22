# P2-08: 20 chargers and the Phase 2 check

## 1. Goal
Run the whole sample network and show Phase 2's "Done when". Plan:
`docs/plans/P2-08-fleet-and-tests.md`.

## 2. Done
- `bash simulator/fleet.sh`: KR-12 on the simulator, 19 more in the `fleet` service (`simulator/fleet/`).
- `Simulation::PrepareFleet` sets their passwords (development only); test chargers untouched.
- `bash simulator/repeat.sh`: the same start twice through the real gateway.
- Fixed from P2-07: "cars" counted unfinished sessions; now plugs that are charging.

## 3. Decisions
- No browser tests: Arjun declined `capybara` and `cuprite`. AGENTS.md section 8 asks for one per
  main journey, so this is an open gap.
- The fleet runs on the gateway's image, so it needed no new gem.

## 4. Checks
- RSpec 154, gateway RSpec, RuboCop, Brakeman clean.
- `repeat.sh`: both replies gave transaction ID 5, one session.
- 20 online, no failed messages, no plug with two active sessions, fleet used about 30 MB.
- Built-in browser: stopping the chargers turned every tile offline on the open page.

## 5. Problems
Stopping the fleet leaves its charges unfinished. They close as "missing stop" for review.

## 6. Left to do
Arjun's OK for Phase 2. No Phase 3 work before that.
