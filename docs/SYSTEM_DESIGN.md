# ChargeOps system design

Dec 21, 2026 · @Arjun

ChargeOps runs as six small processes on one server. Chargers talk to a thin gateway, the gateway passes every message through Redis, and Rails makes every decision and saves it in Postgres. The features it supports are in the [ChargeOps PRD](https://claude.ai/artifact/UyXk2rNftPMF6fV1kFjeMv).

## Why the system exists

A charger can deliver electricity safely and measure it. It does not know who the customer is, what the price is, or which charger across the city has stopped working. ChargeOps knows those things, so a charging session only works when the two talk to each other.

| The charger knows | ChargeOps knows |
| --- | --- |
| Whether a cable is plugged in | Which customer owns the card that was tapped |
| Its meter reading | The price at this site |
| Its own faults | Whether the card is allowed to charge |
|  | The state of all 20 chargers at once |

### Load it is built for

The design targets 20 chargers. At peak, all 20 charge at once and send about 3 messages a second:

- **Meter readings:** 20 chargers, one every 10 seconds = 2 a second
- **Heartbeats:** 20 chargers, one every 20 seconds = 1 a second

This load is small, so the design favours simple parts over fast ones. If every charger ran non-stop for 90 days, that would be about 15.6 million meter readings, which one indexed Postgres table can hold.

## Architecture

*Diagram: Every charger message passes through the gateway and Redis to reach Rails (System architecture · 6 processes on one server)*

Web, consumer and worker are the same Rails code started with three different commands. The gateway is a separate, much smaller Ruby program.

| Process | Its job | When it restarts |
| --- | --- | --- |
| 1. Gateway | Keeps a WebSocket open to each charger and passes messages both ways | All chargers disconnect, then reconnect |
| 2. Web | Operator console, MCP server, creates commands | Console pauses for a moment; chargers don’t notice |
| 3. Consumer | Reads each charger message, runs the logic, writes the reply | Messages wait in Redis until it is back |
| 4. Worker | Timed checks, alerts, daily summary, deleting old readings | Jobs run a little late |
| 5. Redis | Holds messages in transit | Messages pause |
| 6. Postgres | Holds everything permanent | Nothing can be saved until it is back |

### Why chargers don’t connect straight to Rails

- **Different message format.** Rails’ WebSocket feature, Action Cable, wraps every message in its own format. A charger sends plain OCPP, and we can’t change the charger.
- **Rails is deployed often.** If chargers were connected to Rails, every deploy would disconnect all 20. The gateway rarely changes, so chargers stay connected while Rails restarts.

## Gateway

The gateway is plain Ruby with no Rails. It uses the `async-websocket` gem and runs on the Falcon web server. One process can hold all 20 connections, because `async` works like Node’s event loop.

### How a charger connects

1. The charger opens `wss://ocpp.<domain>/ocpp/KR-12` and asks for the `ocpp1.6` subprotocol.
2. It logs in with HTTP Basic auth: the username is its charger ID, and the password is its own. An unknown ID or a wrong password is refused.
3. The gateway gives this connection a unique **connection ID** and sends Rails a “connected” event. If the same charger still has an older connection open, the gateway closes it.
4. Rails saves the connection ID as the charger’s current connection and marks the charger online.

HTTP Basic is the login method [OCPP-J 1.6 itself defines](https://docs.zephyrproject.org/latest/services/connectivity/networking/api/ocpp.html), so the same login works with real chargers that support it.

### Charger passwords

Rails generates a random password when an admin adds a charger and shows it once. Postgres stores only a hash. Rails copies the hashes to Redis, so the gateway can check a login without a database. Rails rebuilds that copy each time it starts.

### How a disconnect is handled

When a connection closes, the gateway sends a “disconnected” event with its connection ID. Rails ignores the event unless it matches the charger’s current connection.

This matters when a charger reconnects quickly. KR-12 may already be on connection 2 when the gateway notices that connection 1 died. Without the check, Rails would mark a working charger offline.

## Message flow

*Diagram: One message makes a full round trip before the charger moves on (Round trip of one charger message · 7 steps)*

All decisions happen in one place, the consumer. The gateway and Redis only carry messages.

### What is in Redis

| Name | From → to | Carries |
| --- | --- | --- |
| `ocpp:inbound` (stream) | Gateway → consumer | Charger messages, plus connected and disconnected events |
| `ocpp:commands` (stream) | Web → gateway | Commands for chargers, each with an expiry time |
| `ocpp:results` (stream) | Gateway → consumer | Chargers’ answers to commands |
| `ocpp:reply:<charger>:<connection>:<msgId>` (key) | Consumer → gateway | The reply to one message, deleted after 60 seconds |
| `ocpp:chargers` (hash) | Rails → gateway | Charger IDs and password hashes |

The reply key includes the connection ID because a charger may start its message numbers again from 1 after a restart. Without it, an old reply could be sent for a new message.

### Rules the consumer follows

- **One message at a time, in order.** This keeps each charger’s events in the right sequence. It is enough for 3 messages a second.
- **Save, reply, then mark as done.** If the consumer crashes halfway, it reads the same message again when it restarts. Every handler is built to accept a repeat.
- **Only one consumer runs.** During a deploy, Kamal starts the new container before it stops the old one. A Postgres lock makes the second consumer wait.
- **Slow reply.** If the gateway gets no reply in 5 seconds, it sends the charger an OCPP error (`CALLERROR`, `InternalError`). The message stays in the queue and Rails still handles it.
- **Bad message.** After 3 failed tries, the message is saved in a `failed_messages` table and the consumer moves on, so one bad message can’t block the rest. A database outage doesn’t count as a failed try.

## Charger events

Each event has its own handler class, like a message handler in NestJS. The table follows one customer’s visit from top to bottom.

| Event | When the charger sends it | What Rails does | Reply | If it arrives twice |
| --- | --- | --- | --- | --- |
| BootNotification | It powers on or restarts | Saves model and firmware | Accepted, current time, heartbeat interval of 20 s | Saves the same values again |
| Heartbeat | Every 20 seconds | Updates “last seen” | Current time | No effect |
| StatusNotification | A connector changes state | Saves the status, updates the console; Faulted raises an alert | Empty | No second alert while one is open |
| Authorize | The customer taps a card | Looks up the ID tag | Accepted, Blocked, or Invalid for an unknown tag | Same answer |
| StartTransaction | Charging starts | Checks the tag again, creates the session with the start reading and today’s price | Transaction ID and tag status | Returns the existing session |
| MeterValues | Every 10 seconds while charging | Saves the reading, updates the live graph | Empty | Skips a reading it already has |
| StopTransaction | Charging ends | Saves the end reading, closes the session, creates the bill | Empty | Finds the session closed, creates no second bill |

Every message also updates the charger’s “last seen” time. Rails uses the time the gateway received the message, not the time Rails handled it. Otherwise, clearing an old queue would make a dead charger look alive.

### Recognising a repeated start

A unique database index on **connector, ID tag and start time** makes a second session impossible. The message ID isn’t used, because a retry may carry a new one.

```ruby
class StartTransactionHandler
  def call(connector, payload)
    key = {
      connector: connector,
      id_tag_code: payload["idTag"].upcase,
      started_at: payload["timestamp"]
    }
    session = ChargingSession.find_by(key) || start_new(key, payload)

    { transactionId: session.id, idTagInfo: { status: tag_status(key[:id_tag_code]) } }
  end

  private

  def start_new(key, payload)
    # The charger may never have sent a stop for the last car.
    key[:connector].close_unfinished_session

    ChargingSession.create!(**key, start_wh: payload["meterStart"]) do |s|
      s.copy_price_from(key[:connector].site.tariff)
    end
  end
end
```

### Two OCPP details that shape the code

- **The transaction ID must be a whole number.** The session’s own database ID is used, so sessions can’t have UUID keys.
- **StartTransaction always needs a transaction ID in the reply, even for a blocked card.** Rails saves the session as Rejected and replies Blocked, and the charger stops. A rejected session is never billed.

### Connector statuses

The console shows every OCPP 1.6 status, including SuspendedEV (the car has paused, often because it is full) and SuspendedEVSE (the charger has paused). It adds one of its own: Offline.

## Commands to chargers

*Diagram: Every command ends as Accepted, Rejected or Timed out (Life of a command · 3 possible endings)*

The operator’s page never freezes. It shows “Sending” and updates by itself when the answer arrives.

| Command | What it needs | Charger’s answer | Saved as |
| --- | --- | --- | --- |
| RemoteStartTransaction | A customer’s ID tag and a connector | Accepted or Rejected | Same |
| RemoteStopTransaction | The transaction ID | Accepted or Rejected | Same |
| Reset | Soft or Hard | Accepted or Rejected | Same |
| UnlockConnector | A connector | Unlocked, UnlockFailed or NotSupported | Unlocked = Accepted; the other two = Rejected. The charger’s own answer is kept beside it |

For a remote start, Accepted only means the charger will try. The session is created when the charger sends its normal StartTransaction.

### Rules

- **Commands expire after 30 seconds.** Without this, a reset clicked while the gateway was down could run minutes later, in the middle of someone’s charge.
- **No automatic retry.** If a command can’t be sent, it shows Timed out and the operator clicks again.
- **A late answer wins.** If the charger answers after 30 seconds, its real answer replaces Timed out.
- **The gateway only acts on chargers connected to it.** During a deploy, two gateways run for a few seconds. Both read every command, and only the one holding that charger sends it.
- **Offline chargers can’t be sent commands.** Their buttons are disabled in the console.

### Commands from the AI assistant

The `reset_charger` tool only creates a pending action. An operator approves or declines it in the console within 5 minutes. If approved, it then follows the same path as a button click. The [PRD](https://claude.ai/artifact/UyXk2rNftPMF6fV1kFjeMv) has a diagram of the full approval flow.

## Offline and stuck detection

*Chart: Both kinds of failure raise an alert inside the 2-minute target (Time from failure to alert · 2 cases)*

A broken charger often can’t report its own problem, so ChargeOps watches from outside.

- **Connection closes:** the charger shows as offline at once. The alert waits 60 seconds, so a gateway deploy or a short internet drop doesn’t send 20 false alarms.
- **Charger goes silent:** the connection looks open but nothing arrives. A job runs every minute and marks a charger offline after more than 40 seconds without a message.
- **Rails itself is behind:** before marking silent chargers offline, the job checks that the consumer is keeping up. If messages are waiting, it raises one “consumer is behind” alert instead of blaming the chargers.

A session stays open while its charger is offline, and continues when the charger reconnects.

### Stuck sessions

The same job flags a session when its connector says Charging but the energy reading has not gone up for 10 minutes. It skips cars that paused by themselves (SuspendedEV) and chargers that are already offline.

### Alerts

Each problem has at most one open alert per charger or connector. The worker sends it to Slack or email, and an operator acknowledges it in the console.

## Billing

Rails creates the bill at the moment a session closes, in the same database transaction. So a normal session can’t close without its bill, and a bill can’t exist for a session that is still open.

```latex
\text{bill} = \operatorname{round}\left(\frac{\text{energy in Wh} \times \text{rate in paise per kWh}}{1000}\right) + \text{session fee in paise}
```

### Worked example

| Step | Value |
| --- | --- |
| Start reading | 10,000 Wh |
| End reading | 22,500 Wh |
| Energy used | 12,500 Wh (12.5 kWh) |
| Rate, copied from the site at the start | 1,800 paise per kWh (₹18) |
| Session fee | 2,000 paise (₹20) |
| Bill | 22,500 + 2,000 = 24,500 paise = **₹245** |

### Rules

- **The price is fixed at the start.** The session keeps its own copy of the rate and fee, so changing a site’s price never changes a running or finished session.
- **Whole numbers only.** Energy is stored in Wh and money in paise, so decimals can’t cause rounding errors.
- **One bill per session.** A unique database index enforces it.
- **A wrong meter is not billed.** If the end reading is lower than the start reading, the session is marked for review instead.
- **No real payment in the MVP.** The driver is simulated and the bill is only recorded.

## Prepaid charging (after the MVP)

When a driver pays before charging, the charger needs its own limit. It doesn’t know how much was paid. If only our app knows, and the server fails halfway, the charger keeps going until the car is full and the company loses the money.

### Two limits work together

1. **Our app turns the money into energy.** With ₹200 paid, a ₹20 fee and ₹18 per kWh: (200 − 20) ÷ 18 = 10 kWh.
2. **It sends the limit to the charger, then starts the charge.** If the charger doesn’t accept the limit, the charge doesn’t start and the money is refunded.
3. **Our app also watches the readings** and sends RemoteStopTransaction at 10 kWh. This alone is never exact, because readings come every 10 seconds. A 60 kW charger delivers about ₹3 of power in that time.

| Situation | Limit only in our app | Limit in the charger too |
| --- | --- | --- |
| Everything works | Stops just after 10 kWh | Stops at 10 kWh |
| Server fails at 5 kWh | Keeps charging until the car is full | Stops at 10 kWh |
| Server comes back | Bill is higher than what was paid | Final reading arrives, bill matches |

### How the limit is sent

OCPP 1.6 has no standard message for this. A custom `DataTransfer` message can carry the limit, and the charger must be built to understand it, so our simulator will be. OCPP 2.1 has the feature built in. The [Open Charge Alliance’s paper on UPI payments](https://openchargealliance.org/wp-content/uploads/2025/11/OCA-Whitepaper-OCPP-UPI-mobile-payments.pdf) describes both.

### Refunds

If the driver uses less than they paid, the difference is refunded. This needs a payment page opened from the QR code. A fixed UPI QR sticker can’t be refunded.

## Console, MCP and AI

The console and the AI assistant share the same rules. Both go through the same role checks and write to the same audit log. The console’s Ask bar uses the same tool classes as the MCP server.

### Live updates in the console

1. The consumer saves a change, such as a new meter reading.
2. It sends a small piece of updated HTML (a Turbo Stream) through Redis.
3. The web process passes it to every open browser over Action Cable.

Action Cable suits this job because both ends are Rails’ own code. It must use the Redis adapter, because the consumer and the web app are separate processes.

### MCP server

- **Address:** `https://app.<domain>/mcp`, served by the web process with the official Ruby `mcp` gem.
- **Stateless:** each request builds a fresh server object for the current user. [This mode works with any number of web processes](https://ruby.sdk.modelcontextprotocol.io/server/transports/).
- **Login:** each user creates a personal token in the console, and Postgres stores only its hash. The token leads to a user, and the user’s role decides which tools are allowed.
- **Audit:** every tool call is recorded with the user, tool, inputs, result and source = AI.

How Claude sends the token depends on where it runs:

| Client | Token login | Status |
| --- | --- | --- |
| MCP Inspector | A header set in the tool | Use for local testing |
| Claude Code | `claude mcp add --transport http --header "Authorization: Bearer …"` | [Documented](https://code.claude.com/docs/en/mcp) |
| Claude web and Desktop | “Request headers” when adding a custom connector | [Marked as beta for some organisations](https://claude.com/docs/connectors/custom/remote-mcp); check that the field appears in your account |

If the field is missing, the demo can use Claude Code. OAuth sign-in would be the full fix after the MVP.

### Daily AI summary

At 08:00 IST the worker collects the previous day’s faults, offline periods, stuck sessions and revenue. It asks an LLM API for a short summary, saves it and posts it to Slack. If the API fails, it retries once and then skips that day.

## Data model

*Diagram: Every charge comes together in the session record (Data model · 18 tables)*

An arrow points to the side that can have many: one charger has many connectors. A plain line means one to one. The table is called ChargingSession because Rails 8’s login generator already creates a table named Session.

### Rules the database enforces

| Rule | Why |
| --- | --- |
| Sessions are unique by connector, ID tag and start time | A repeated start can’t create a second session |
| One bill per session | A repeated stop can’t bill twice |
| Meter readings are unique by session and time | A repeated reading is stored once |
| Session IDs are whole numbers | OCPP 1.6 needs a whole-number transaction ID |
| Passwords and tokens are stored only as hashes | A leaked database doesn’t leak logins |

Meter readings older than 90 days are deleted every night. The session keeps its totals and its bill, so old bills can still be explained.

ChargerEvent keeps each charger’s history, so the AI assistant can answer “Why did KR-12 keep failing last night?”. The exact columns, types and indexes are in the [ChargeOps database design](https://claude.ai/artifact/WQ8Ty7VKQKm2Mrx2TPv6R8).

## Code layout and deployment

Everything lives in one Git repository, with the gateway and the Rails app side by side.

```text
chargeops/
├── web/                  Rails app: runs as web, consumer and worker
│   ├── app/ocpp/         one handler class per charger event
│   ├── app/mcp/          one class per MCP tool
│   ├── app/services/     billing, commands, alerts
│   ├── app/jobs/         offline check, daily summary, clean-up
│   └── app/policies/     Pundit role rules, used by console and MCP
├── gateway/              plain Ruby, its own Gemfile and Dockerfile
├── simulator/            script that runs 20 fake chargers
└── compose.yml           starts everything on your laptop
```

### On your laptop

`docker compose up` starts all six processes and the simulator.

### On the server

| Kamal service | Runs | Address | Deployed |
| --- | --- | --- | --- |
| `chargeops` | Web, consumer, worker | `app.<domain>` | Often |
| `chargeops-gateway` | Gateway | `ocpp.<domain>` | Rarely |
| Accessories | Postgres, Redis | Private, not on the internet | Almost never |

Two separate services mean a Rails deploy never disconnects a charger. [Kamal’s proxy](https://kamal-deploy.org/docs/configuration/proxy/) sends each address to the right service and sets up HTTPS certificates automatically. Redis saves its data to disk, so waiting messages survive a restart.

### Every push to GitHub

GitHub Actions runs RuboCop, Brakeman, bundler-audit and RSpec. If all pass on the main branch, it deploys. Secrets stay in Kamal secrets, never in Git.

## What happens when something fails

A charge already in progress continues in every case below, because the charger delivers the power itself. What stops is the information and control.

| What fails | What people see | How it recovers |
| --- | --- | --- |
| One charger loses internet | Offline at once; alert if not back in 60 s | It reconnects and sends any start or stop it couldn’t deliver |
| Gateway restarts | All chargers offline briefly; commands sent in that moment time out | Chargers reconnect; no alerts if they are back in 60 s |
| Gateway crashes without warning | Chargers look online for up to 100 s | The minute check marks them offline; Docker restarts the gateway |
| Consumer stops | Chargers get error replies; one “consumer is behind” alert | It works through the waiting messages in order; repeats do no harm |
| Web app is down | Console and AI assistant unavailable | Docker restarts it; charger messages were never affected |
| Redis is down | No messages or commands move; chargers can’t log in | Chargers retry; messages already saved to disk are kept |
| Postgres is down | Nothing is saved; jobs pause | The consumer holds its message and retries until Postgres is back |
| A charger never sends StopTransaction | The session looks open | When that connector starts a new session, the old one closes, is billed at its last reading and is marked for review (`review_reason`) |
| Slack or the LLM API is down | An alert is late, or that day’s summary is missing | Slack is retried; the summary is retried once |
| The whole server is down | The console, commands and alerts all stop, so nobody is told | Restart by hand; an outside uptime monitor is planned after the MVP |

## Decisions and their cost

| Decision | Instead of | Why | What it costs |
| --- | --- | --- | --- |
| Separate gateway | WebSocket code inside Rails | Rails deploys don’t disconnect chargers | One more service to run |
| Gateway in Ruby | Node.js | One language, and the project is meant to show Ruby | Async Ruby has a learning curve; Node stays possible because the gateway only talks to Redis |
| Redis Streams | Kafka, or HTTP calls to Rails | Keeps order, waits while Rails is down, and Redis is needed anyway | Not built for very large loads |
| One consumer | Several in parallel | Order comes free | One slow message delays the rest; many more chargers would need the queue split by charger |
| No outbox for commands | A table that keeps retrying | A person is watching and can click again | A command is lost if Redis is down |
| Password per charger | Trusting the charger ID | Nobody can pretend to be a charger | Passwords to create and store |
| Plain Postgres table for readings | A time-series database | At most 15.6 million rows | A nightly clean-up job |
| AI actions approved in the console | Letting the AI act alone | A wrong request can’t reach a charger | The operator has to switch from the chat to the console |
| One server | Several | Cheap and simple for a demo | If it fails, all of ChargeOps stops |

## Open points

- [ ] Pick a charger simulator that supports OCPP 1.6J and HTTP Basic auth. If none does, our own Ruby script covers it.
- [ ] Test a long WebSocket connection through Kamal’s proxy in phase 0. Its documentation doesn’t mention WebSockets.
- [ ] Check whether “Request headers” appears when adding a custom connector in Claude.
- [x] Decide whether bills need GST. Decided: no GST for now.
- [ ] Choose Slack or email, the LLM provider and the VPS provider.

## Sources

- [OCPP 1.6 message schemas](https://github.com/mobilityhouse/ocpp), Mobility House open-source library
- [OCPP charge point library](https://docs.zephyrproject.org/latest/services/connectivity/networking/api/ocpp.html), Zephyr Project, for HTTP Basic login
- [Kamal proxy configuration](https://kamal-deploy.org/docs/configuration/proxy/)
- [MCP Ruby SDK transports](https://ruby.sdk.modelcontextprotocol.io/server/transports/)
- [Adding a custom connector](https://claude.com/docs/connectors/custom/remote-mcp) and [connector authentication](https://claude.com/docs/connectors/building/authentication), Claude documentation
- [MCP in Claude Code](https://code.claude.com/docs/en/mcp)
- [OCPP and UPI mobile payments](https://openchargealliance.org/wp-content/uploads/2025/11/OCA-Whitepaper-OCPP-UPI-mobile-payments.pdf), Open Charge Alliance
