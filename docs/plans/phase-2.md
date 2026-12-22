# Phase 2 plan: chargers come alive

Status: **confirmed by Arjun.** Task 1 done; each next task is discussed first.
Source: BUILD_PLAN "Phase 2", SYSTEM_DESIGN, DATABASE_DESIGN.

## What you get
Simulated chargers connect to the app. The home screen shows each one as a tile that changes by
itself when the charger does, and a charger's page shows what it is doing now.
**Done when:** stopping a simulator turns its tile offline without a refresh, and a repeated
StartTransaction still gives one session.

## How a message travels

```
simulator --WebSocket--> gateway --> Redis stream ocpp:inbound --> consumer --> Postgres
simulator <------------- gateway <-- Redis key ocpp:reply:... <-- consumer
                                                   consumer --Turbo Stream (via Redis)--> browser
```

| Part | Does | Built with | Code lives in |
| --- | --- | --- | --- |
| Simulator | Pretends to be chargers | shiv3/ocpp-cp-simulator (Docker), a shell script | `simulator/` |
| Gateway | Holds connections, checks passwords, passes messages. No decisions, no Postgres | plain Ruby, Falcon, async-websocket, redis, bcrypt | `gateway/lib/` |
| Consumer | Reads one message at a time and decides | Rails, started by `bin/consumer` | `web/app/services/ocpp/` |
| Live screen | Pushes changes to the browser | Turbo Streams over Action Cable (Redis) | `web/app/components/`, `web/app/views/` |
| Timed check | Marks silent chargers offline every minute | Solid Queue recurring job | `web/app/jobs/` |

## Where data is stored

**Postgres (permanent)**, new tables, columns as in DATABASE_DESIGN:
- `charger_events`: history of boot, online, offline and status changes.
- `charging_sessions`: one row per charge: connector, card code, start and latest reading in Wh,
  price copied at the start, status.
- `meter_values`: each reading during a charge.
- `failed_messages`: messages that failed 3 times.
- Existing `chargers` and `connectors` get their live fields filled in (online, connection ID,
  last seen, status).

**Redis (in transit only)**
- `ocpp:inbound`: messages and connect/disconnect events, gateway to consumer.
- `ocpp:reply:<charger>:<connection>:<msgId>`: one reply, deleted after 60 seconds.
- `ocpp:chargers`: charger IDs and password hashes, written by Rails for the gateway.

## Logic

**Login.** The charger opens `/ocpp/KR-12` with its ID and password. The gateway reads the hash from
`ocpp:chargers` and compares. The charger sends the password as raw bytes, so the gateway turns
them back into the 40-character text first. Wrong or unknown: refused. Each connection gets a new
connection ID; an older connection from the same charger is closed.

**Consumer.** Takes one message, saves to Postgres, writes the reply, then marks it done. If it
crashes halfway it reads the same message again, so every handler must give the same result twice.
A Postgres lock stops a second consumer. After 3 failures the message goes to `failed_messages`.
If the gateway gets no reply in 5 seconds it sends the charger an error.

| Message | What Rails does | Reply | Sent twice |
| --- | --- | --- | --- |
| BootNotification | Saves model and firmware | Accepted, time, heartbeat 20 s | Same values saved |
| Heartbeat | Updates "last seen" | Time | No effect |
| StatusNotification | Saves connector status, adds history | Empty | History only when status changes |
| Authorize | Looks up the card | Accepted, Blocked or Invalid | Same answer |
| StartTransaction | Creates the session, copies the price | Transaction ID and card status | Returns the same session |
| MeterValues | Saves the reading | Empty | Same reading skipped |
| StopTransaction | Saves the end reading, closes the session | Empty | Already closed |

`SecurityEventNotification` (the simulator sends it) gets an empty reply. Other unknown messages
get `NotImplemented`.

**Offline.** A closed connection marks the charger offline at once, but only if the connection ID
is the current one. A silent charger is marked offline after 40 seconds by the minute job. If the
consumer is behind, the job does nothing, so chargers are not blamed.

**Live screen.** After saving, the consumer sends the changed tile to open browsers. The browser
swaps that piece of HTML; no reload and no JavaScript of our own.

## Tasks, one branch each, discussed before each
1. Simulator script, one charger.
2. Gateway: login, connection ID, passing messages. Plan: [P2-02](P2-02-gateway.md).
3. Redis streams, reply keys and the consumer. Plan: [P2-03](P2-03-consumer.md).
4. History, session and reading tables. Plan: [P2-04](P2-04-tables.md).
5. The other five handlers, in the order of a visit. Plan: [P2-05](P2-05-handlers.md).
6. Offline check. Plan: [P2-06](P2-06-offline-check.md).
7. Living network on Home and the live charger page. Plan: [P2-07](P2-07-live-screens.md).
8. 20 chargers, browser tests and the phase check. Plan: [P2-08](P2-08-fleet-and-tests.md).

## Not in this phase
Bills, remote commands, alerts and the live graph (Phase 3). A Faulted charger shows as Faulted but
raises no alert yet, and a finished session has no bill yet.

## Agreed with Arjun
1. Add gem `redis` to `web` and `gateway`, and `bcrypt` to `gateway`.
2. Simulator passwords: work each one out from one local secret (`SIM_SECRET`) plus the charger
   ID. A development-only command sets them in the database. No password list is saved anywhere.
3. Not yet checked: whether one simulator container can give 20 chargers different passwords. If
   not, the script starts one per charger.
