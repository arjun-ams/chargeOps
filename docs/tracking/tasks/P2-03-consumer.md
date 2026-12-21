# P2-03: the consumer

## 1. Goal
Rails reads charger messages, saves them and replies. Plan (confirmed):
`docs/plans/P2-03-consumer.md`, including the change of order.

## 2. Done
- `bin/consumer`, `Ocpp::Consumer`, `ConsumerLock`, `Dispatcher`, `Presence`, `Message`.
- Handlers: BootNotification, Heartbeat, SecurityEventNotification.
- Table `failed_messages` (migration 20261222090000).

## 3. Decisions
- The lock has its own database connection, and is checked in Postgres before each message.
- Tries are counted in the Redis hash `ocpp:tries`.
- A set-aside call is answered with `InternalError`.
- Online, offline and last seen are written with `update_all`: not user edits, no audit rows.
- Compose restarts the consumer if it exits. Restart it by hand after changing code.

## 4. Checks
- RSpec 108, RuboCop and Brakeman clean (see commit).
- Real simulator: boot accepted, heartbeats answered, vendor/model/firmware saved, online;
  stopping it showed offline. Nothing left unfinished, no failed messages.
- Consumer stopped, then simulator started: messages waited and were handled on restart.

## 5. Problems
The simulator sends nothing more if its boot gets an error, so after a consumer outage it stays
quiet until restarted. A charger left like this counts as silent for the offline check (task 6).

## 6. Left to do
Nothing. Next is task 4, the other three tables.
