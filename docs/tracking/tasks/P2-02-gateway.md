# P2-02: the gateway

## 1. Goal
Chargers log in with their own password and their messages land in Redis.
Plan (confirmed): `docs/plans/P2-02-gateway.md`.

## 2. Done
- `gateway/lib/gateway/`: app, login, connections, connection, bus. Test gateway removed.
- `Gateway::SyncChargers` copies ID and hash to `ocpp:chargers`; `bin/rails gateway:sync` at start.
- Gems: `redis` (web, gateway), `bcrypt`, `rspec` (gateway). CI: gateway job, Redis for both.

## 3. Decisions
- **The reply key holds the whole OCPP frame** (`[3,id,payload]`); the gateway sends it as is and
  deletes the key on reading. Task 3 must write it this way, with a 60 s expiry.
- The copy runs from an `after_commit` on Charger, so seeds and the console are covered too.
- Messages over 64 KB are refused before they are read, which also closes that connection.

## 4. Checks
- Gateway RSpec 9 examples, web RSpec 96, RuboCop and Brakeman clean.
- Real simulator: connects with its password; boot message gets InternalError after 5 s
  (expected until task 3). A wrong password is refused with 401.
- Redis stopped, with a test client: message answered InternalError after 1 s, new login 503,
  same connection worked again after Redis returned.
- CI changes not run on GitHub (nothing pushed).

## 5. Problems
The simulator sends nothing more after its boot message fails, so it cannot show an outage.

## 6. Left to do
Nothing. Next is task 3, the consumer.
