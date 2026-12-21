# P2-02 plan: the gateway

Status: **confirmed by Arjun and built.** See the task file.

## Goal
Chargers log in with their own password, and every message they send lands in Redis. The gateway
only carries messages: no decisions, no Postgres.

## What happens

**Connecting**
1. The charger opens `/ocpp/KR-12`, asks for `ocpp1.6` and sends its ID and password.
2. The gateway turns the raw password bytes back into 40 characters.
3. It reads that charger's hash from Redis and compares with bcrypt.
4. Right: the connection opens, gets a new connection ID, and a `connected` event goes to Redis.
   An older connection of the same charger is closed.

| Problem | Answer |
| --- | --- |
| Unknown charger, wrong password, or username differs from the address | Refused (401) |
| `ocpp1.6` not asked for | Refused (400) |
| Redis unreachable | Refused (503); the charger retries |

**Each message**
1. A charger call `[2, id, action, payload]` is added to the stream `ocpp:inbound`.
2. The gateway checks for the reply key `ocpp:reply:<charger>:<connection>:<id>` every 50 ms.
3. Found: sent to the charger. Not found in 5 seconds: it sends `InternalError`.
4. Redis down: it sends `InternalError` at once.
5. A charger's answer to a command (`[3,...]` or `[4,...]`) goes to `ocpp:results`. Commands
   themselves come in Phase 3.
6. Broken JSON or a message over 64 KB is logged and rejected.

**Disconnecting:** a `disconnected` event with the connection ID, so Rails can ignore old ones.

## Where things are stored (Redis only)

| Name | Written by | Holds |
| --- | --- | --- |
| `ocpp:chargers` (hash) | Rails | charger ID → password hash |
| `ocpp:inbound` (stream, about 100,000 entries kept) | gateway | `type`, `charger`, `connection`, `at`, `msg_id`, `action`, `payload` |
| `ocpp:results` (stream) | gateway | the same, for command answers |
| `ocpp:reply:...` (key, 60 s) | Rails (task 3) | the reply |

`at` is the time the gateway received the message. Open connections are held in the gateway's
memory only, so a restart drops them and chargers reconnect.

## Code

| File | Job |
| --- | --- |
| `gateway/lib/gateway/app.rb` | Accepts the WebSocket |
| `gateway/lib/gateway/login.rb` | Checks ID and password |
| `gateway/lib/gateway/connection.rb` | One charger's read and reply loop |
| `gateway/lib/gateway/connections.rb` | Who is connected; closes old ones |
| `gateway/lib/gateway/bus.rb` | The only file that talks to Redis |
| `web/app/services/gateway/sync_chargers.rb` | Copies ID and hash to Redis |

`test_gateway.rb` is replaced. Rails copies the hashes when it starts and whenever a charger is
added, renamed or given a new password. If Redis is down at that moment the change is still saved,
and a warning is logged. The minute job in task 6 copies them again as a safety net.

## Tools
Plain Ruby, Falcon, `async-websocket`, `redis`, `bcrypt`. Falcon handles all chargers in one
process, like Node's event loop: while one waits for a reply, the others carry on.

Checking a bcrypt password takes about a quarter of a second and pauses that loop. If all 20
reconnect together, the last one waits about 5 seconds. Fine for this size.

## Tests
- `rspec` for the gateway (a documented tool, new in `gateway/`), against a real Redis: right and
  wrong login, message stored, reply delivered, 5-second error, Redis down, old connection closed.
- Rails: hashes copied on add, rename and new password.
- CI gets a second job for the gateway, with Redis.
- By hand: run the simulator and read the stream with `redis-cli`.

## What you will see afterwards
The simulator logs in with its password, and a wrong one is refused. Its messages appear in Redis.
It gets `InternalError` after 5 seconds, because nothing replies until the consumer (task 3).
The screens do not change yet.

## Not in this task
Consumer, database tables, live screen, commands, HTTPS (deploy).
