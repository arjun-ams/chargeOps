# P2-03 plan: the consumer

Status: **confirmed by Arjun and built.** See the task file.

## Goal
Rails reads each charger message from Redis, saves what it means and leaves a reply. After this
task the simulator is accepted and stays online.

## What happens to one message
1. Take the next entry from `ocpp:inbound`.
2. Pass it to the handler for its type or action.
3. The handler saves to Postgres.
4. Write the reply to `ocpp:reply:<charger>:<connection>:<msgId>` (whole OCPP frame, 60 s).
5. Mark the entry as done.

It takes one at a time, in order.

## What it handles now

| Entry | What Rails saves | Reply |
| --- | --- | --- |
| `connected` | Online, the connection ID, last seen | none |
| `disconnected` | Offline, only if the connection ID is the current one | none |
| BootNotification | Vendor, model, serial number, firmware | Accepted, time, heartbeat 20 s |
| Heartbeat | Last seen | Time |
| SecurityEventNotification | Nothing | Empty |
| Anything else | Nothing | `NotImplemented` until task 5 |

Every message moves "last seen" forward to the time the gateway received it, never backwards.

## When something goes wrong

| Problem | What the consumer does |
| --- | --- |
| It crashes halfway | On restart it reads the unfinished entry first. Saving twice gives the same result |
| A message always fails | After 3 tries, saved in `failed_messages`, replied with `InternalError`, and skipped |
| Postgres is down | Waits and retries the same message; not counted as a try |
| Redis is down | Waits and reconnects |
| A second consumer starts | It waits for a Postgres lock held by the first |
| Unknown charger (deleted meanwhile) | Logged and marked done |

## Where things are stored
- **Postgres:** existing columns on `chargers`, and the new table `failed_messages` (columns as in
  DATABASE_DESIGN). A migration creates it, like `prisma migrate`.
- **Redis:** a consumer group on `ocpp:inbound`, which remembers what is not yet done (like an
  unacknowledged job in BullMQ), and the reply keys.

## Code

| File | Job |
| --- | --- |
| `web/bin/consumer` | Starts the loop (replaces the placeholder) |
| `web/app/services/ocpp/consumer.rb` | Read, dispatch, reply, mark done, retries, lock |
| `web/app/services/ocpp/dispatcher.rb` | Picks the handler |
| `web/app/services/ocpp/handlers/*.rb` | One class per action, like NestJS message handlers |
| `web/app/models/failed_message.rb` | The new table |

The consumer does not reload code by itself, so it needs a restart after a change.

## Tools
Rails, Active Record, the `redis` gem, Redis Streams, a Postgres advisory lock. No new gems.

## Tests
- Each handler run twice with a message recorded from the simulator.
- Crash after saving: read again, one result.
- Three failures: one `failed_messages` row, the next message still handled.
- Database outage: not counted.
- A disconnect from an old connection changes nothing.
- A second consumer waits.
- By hand: the simulator is accepted, its charger shows online after a page refresh, and stopping
  it shows offline.

## Changes to the Phase 2 order
`failed_messages` moves here from task 4, and BootNotification and Heartbeat move here from task 5,
so one charger works from end to end early. Their history rows are added with the tables in task 4.

## Not in this task
The other five messages, live screen updates (refresh to see changes), the offline check.
