# ChargeOps PRD

Dec 21, 2026 · @Arjun

## Overview

ChargeOps is a management platform for a network of EV chargers. It talks to chargers over OCPP 1.6J, tracks charging sessions, bills customers, raises alerts, and gives operators an AI assistant (over MCP) that answers questions about the network and can take safe, confirmed actions.

The project is a portfolio build. It shows four skills in one working product: full-stack development (Ruby on Rails), IoT and integration, MCP and AI, and DevOps, plus an internal operator tool.

### Goals

- Run a working OCPP backend that 20 simulated chargers can connect to
- Give operators one console to monitor, control and bill the network
- Let operators ask an AI assistant about charger health and sessions, using live data
- Deploy it publicly with automated tests and CI/CD

### Success criteria

- 20 simulated chargers stay connected for 1 hour with no dropped sessions
- An offline charger raises an alert within 2 minutes
- Every finished session gets a correct bill automatically
- The AI assistant answers questions about chargers, faults and sessions correctly, and every AI action is confirmed and audited
- A live URL, a public GitHub repo with a README, and a 2–3 minute demo video

## Problem and users

A company running about 20 chargers across a city deals with the same problems every day: chargers go offline unnoticed, sessions get stuck, customers dispute bills, and too many cars at one site overload its power supply. Operators need one place to see what is happening, fix it remotely and bill correctly.

ChargeOps serves a single company, so there is no multi-tenant separation.

| Role | Who they are | What they do in ChargeOps |
| --- | --- | --- |
| Admin | Runs the platform | Manages sites, chargers, tariffs, users and roles |
| Operator | Day-to-day network ops | Watches the dashboard, handles alerts, sends remote commands, uses the AI assistant and approves or declines its actions; issues refunds (Adv) |
| Viewer | Manager or analyst | Reads dashboards, reports and the AI assistant’s answers; cannot change anything |
| Customer (simulated) | EV driver | Starts and stops charging with an RFID tag or app ID; gets a bill |

## Scope

The MVP covers charger communication, sessions, basic billing, alerts, the operator console, the full MCP and AI assistant, and DevOps. Advanced features follow once the MVP is live.

| Area | MVP | Advanced |
| --- | --- | --- |
| Charger communication | Core OCPP messages, online/offline detection, remote start/stop/reset/unlock | ChangeConfiguration, diagnostics, firmware tracking, full OCPP message log |
| Sites and chargers | Sites → chargers → connectors, live status | Map view |
| Sessions | Session records, live energy graph, stuck-session detection | Idle fees |
| Customers | RFID/app IDs, authorize or block | Customer portal |
| Billing | Per-kWh tariff per site, automatic bill at session end | Time-of-day pricing, Razorpay test payments, refunds, PDF invoices |
| Load management | — | Site power limit, power shared across chargers, re-balancing |
| Alerts and integrations | Alert rules, Slack or email | Outgoing webhooks, public REST API with API keys |
| Operator console | Dashboard, charger detail page, roles, audit log | Reports, CSV export |
| MCP and AI | All features (see MCP and AI assistant) | — |
| DevOps | Docker Compose, GitHub Actions, Kamal deploy with HTTPS | Sentry, uptime monitoring, backups, staging |

Out of scope: real charger hardware, OCPP 2.0.1, a mobile app for drivers, and real payments.

## Functional requirements

All items below are MVP unless marked (Adv).

### 1. Charger communication (OCPP 1.6J)

- **FR-1.1** Accept WebSocket connections at `/ocpp/<charger_id>` using the `ocpp1.6` subprotocol; reject unknown charger IDs
- **FR-1.2** Handle BootNotification, Heartbeat, StatusNotification, Authorize, StartTransaction, MeterValues and StopTransaction, and reply in valid OCPP format
- **FR-1.3** Mark a charger offline in either of two ways: at once when its WebSocket closes, or when a job that runs every minute finds no heartbeat or message for more than 2 heartbeat intervals
- **FR-1.4** Send RemoteStartTransaction, RemoteStopTransaction, Reset and UnlockConnector, and record each one as a command with the status Sending, Accepted, Rejected or Timed out (no answer in 30 seconds)
- **FR-1.5** (Adv) ChangeConfiguration, GetDiagnostics, firmware status, and a searchable log of every OCPP message
- **FR-1.6** Show command status live on the page through Turbo Streams; sending a command never blocks the page
- **FR-1.7** Handle repeated messages safely: a retried StartTransaction returns the same session and never creates a second one

### 2. Sites and chargers

- **FR-2.1** CRUD for sites (name, address, power limit in kW) → chargers (ID, model, max kW) → connectors
- **FR-2.2** Show live connector status: Available, Preparing, Charging, SuspendedEV, SuspendedEVSE, Finishing, Reserved, Faulted, Unavailable, Offline
- **FR-2.3** (Adv) Map view of all sites with status colours

### 3. Charging sessions

- **FR-3.1** Create a session on StartTransaction; close it on StopTransaction with start/end meter, kWh and duration
- **FR-3.2** Live energy graph for an active session, updated from MeterValues
- **FR-3.3** Flag a session as stuck when it is Charging but energy has not increased for 10 minutes
- **FR-3.4** (Adv) Idle fee per minute after charging ends while the car is still plugged in

### 4. Customers and access

- **FR-4.1** Customers with one or more ID tags (RFID or app ID)
- **FR-4.2** Authorize returns Accepted or Blocked based on the tag’s status, and Invalid for an unknown tag
- **FR-4.3** (Adv) Customer portal with session history and invoices

### 5. Pricing and billing

- **FR-5.1** One tariff per site: price per kWh (₹) plus an optional session fee
- **FR-5.2** Generate a bill automatically when a session ends: kWh × rate + fee
- **FR-5.3** (Adv) Peak and off-peak rates by time of day
- **FR-5.4** (Adv) Razorpay test-mode payments, refunds and PDF invoices

### 6. Smart load management (Adv)

- **FR-6.1** Keep each site’s total draw under its power limit by sending SetChargingProfile to active chargers
- **FR-6.2** Re-balance power when a session starts or ends

### 7. Alerts and integrations

- **FR-7.1** Alert rules: charger offline, fault reported, stuck session
- **FR-7.2** Send alerts to Slack (incoming webhook) or email; operators acknowledge them in the console
- **FR-7.3** (Adv) Outgoing webhooks for events such as `session.completed` and `charger.faulted`
- **FR-7.4** (Adv) Public REST API with API keys

### 8. Operator console

- **FR-8.1** Dashboard: chargers online/offline/faulted, active sessions, today’s kWh and revenue, open alerts
- **FR-8.2** Charger detail page: status, recent sessions, fault history, remote-command buttons with live command status
- **FR-8.3** Roles: Admin, Operator, Viewer, enforced on every page and action
- **FR-8.4** Audit log of every change and remote command: who, what, when, and whether it came from the console or the AI
- **FR-8.5** (Adv) Reports on uptime per charger and revenue per site, with CSV export
- **FR-8.6** Pending AI actions: operators see each request with its reason and expiry time, and approve or decline it here

## MCP and AI assistant

All MCP and AI features are MVP. The Rails app runs an MCP server (Ruby `mcp` gem, Streamable HTTP transport) so Claude Desktop or any MCP client can query and act on the network with the operator’s own permissions. It has seven tools: six read, one acts. The console also has an Ask bar, where the assistant is called Morbis. It uses the same tool classes as the MCP server.

| Tool | Type | Inputs | Returns | Allowed roles |
| --- | --- | --- | --- | --- |
| `list_chargers` | Read | site, status (optional) | Chargers with status and last heartbeat | Viewer, Operator, Admin |
| `charger_status` | Read | charger\_id | Connector status, active session, open alerts | Viewer, Operator, Admin |
| `fault_history` | Read | charger\_id, time range | Fault codes with timestamps and counts | Viewer, Operator, Admin |
| `session_details` | Read | session\_id or charger\_id + date | kWh, duration, cost, customer tag | Viewer, Operator, Admin |
| `site_summary` | Read | site, date | Sessions, kWh, revenue, uptime, faults | Viewer, Operator, Admin |
| `action_status` | Read | pending action ID | Whether the action is pending, approved, declined or expired, and the command’s result | Viewer, Operator, Admin |
| `reset_charger` | Action | charger\_id, type (Soft/Hard), reason | A pending action ID that needs approval | Operator, Admin |

### Requirements

- **AI-1** Every MCP request carries a personal API token; the server maps it to a user and role
- **AI-2** Each tool checks the role before running; a refused call returns a clear permission error
- **AI-3** `reset_charger` never runs directly. It creates a pending action that an operator approves or declines in the console within 5 minutes. A declined or expired action sends nothing to the charger
- **AI-4** Every tool call, read or action, is written to the audit log with user, tool, inputs, result and source = AI
- **AI-5** A daily summary job (Solid Queue recurring task, 08:00 IST) gathers the previous day’s faults, offline periods, stuck sessions and revenue, asks an LLM API for a short summary with recommended actions, saves it, and posts it to Slack
- **AI-6** Tool results return only the fields needed and never include customer personal data beyond tag IDs
- **AI-7** Tool inputs are validated; unknown charger or session IDs return “not found”, not an error trace
- **AI-8** After a reset request, the assistant checks the outcome with `action_status` and reports what the charger answered; it never assumes the reset worked

### How an AI reset runs

*Diagram: A reset reaches the charger only after an operator approves it (AI reset flow · 9 steps, 1 approval)*

An approved reset uses the same command path as the Reset button in the console, so its status, timeout and audit entry work the same way.

### Example questions the assistant must answer

- Which chargers are offline right now?
- Why did KR-12 keep failing last night?
- How much energy did the Koramangala site deliver yesterday, and what was the revenue?
- Reset KR-12 (soft) because it is stuck in Faulted.
- Did the KR-12 reset work?

## Architecture and tech stack

*Diagram: Chargers reach Rails only through the gateway and Redis (ChargeOps architecture · 6 processes on one server)*

Chargers connect to a separate OCPP gateway, because Rails’ Action Cable uses its own protocol and cannot speak raw OCPP. The gateway stays thin: it holds the WebSockets and passes messages through Redis. Rails does all business logic and storage.

### Redis streams and keys

| Name | Written by | Read by | Carries |
| --- | --- | --- | --- |
| `ocpp:inbound` (stream) | Gateway | Stream consumer | Every charger message, plus connected and disconnected events |
| `ocpp:commands` (stream) | Rails web app | Gateway | Remote commands to send to chargers |
| `ocpp:results` (stream) | Gateway | Stream consumer | Chargers’ answers to commands |
| `ocpp:reply:<charger>:<connection>:<msgId>` (key) | Stream consumer | Gateway, waiting with BLPOP for up to 5 seconds | The reply to one charger message |

### How a charging session flows

1. The charger sends StartTransaction over WebSocket to the gateway.
2. The gateway puts it on `ocpp:inbound` and waits on that message’s reply key.
3. The stream consumer creates the ChargingSession and writes the transaction ID to the reply key; the gateway sends it to the charger. A retried StartTransaction gets the same session back.
4. MeterValues update the session; Turbo Streams push the live graph to the console.
5. StopTransaction closes the session; Rails creates the Bill and logs it.

### How a remote command flows

1. An operator clicks a command button or approves an AI request. Rails saves a Command as Sending, puts it on `ocpp:commands`, and the page stays usable.
2. The gateway sends the command to the charger and puts the answer on `ocpp:results`.
3. The stream consumer marks the Command Accepted or Rejected, and Turbo Streams update the page. With no answer in 30 seconds it becomes Timed out.

### How offline detection works

- **Socket closes:** the gateway sends a disconnect event and the charger goes offline at once.
- **Charger goes silent with the socket open:** a job runs every minute and marks a charger offline after more than 2 heartbeat intervals without any message.

### Tech stack

| Layer | Choice |
| --- | --- |
| Backend | Ruby 4.0, Rails 8.1 (Ruby 3.4 only if a gem we need fails on 4.0) |
| Frontend | Hotwire (Turbo, Stimulus), Tailwind CSS, Chartkick for energy graphs |
| OCPP gateway | Ruby with `async-websocket`, run as its own process |
| Messaging | Redis Streams, plus reply keys |
| Database | PostgreSQL |
| Background jobs | Solid Queue, including recurring tasks |
| MCP | Ruby `mcp` gem |
| AI | Claude or OpenAI API for the daily summary and the Ask bar |
| Auth and roles | Rails 8 authentication generator, Pundit |
| Testing | RSpec, FactoryBot |
| CI/CD | GitHub Actions |
| Deploy | Docker, Kamal 2, one VPS with HTTPS |

### Data model

- Site → Charger → Connector
- Customer → IdTag
- Tariff (per site)
- ChargingSession → MeterValue, Bill (table `charging_sessions`; `sessions` belongs to Rails login)
- Alert
- User → ApiToken
- Command (every remote command and its status)
- PendingAction (AI requests waiting for approval) → Command once approved
- AuditLog, DailySummary
- OcppMessage (Adv)

## Non-functional requirements

| Area | Requirement |
| --- | --- |
| Performance | Handle 20 concurrent chargers sending MeterValues every 10 s; dashboard updates within 2 s of a status change; Rails answers each charger message within 5 s |
| Reliability | A charger that reconnects resumes its open session; OCPP messages are processed in order per charger; handlers are idempotent, so a repeated message never creates a duplicate |
| Security | HTTPS everywhere; Rails authentication; role checks on every action; hashed API tokens; secrets in Kamal secrets or env vars, never in Git; Brakeman and bundler-audit in CI |
| Data | Postgres for all records; meter readings in a plain table, with rows older than 90 days deleted; daily database backup (Adv) |
| Observability | Structured JSON logs; `/up` health check; error tracking with Sentry (Adv); uptime monitor (Adv) |
| Cost | Runs on one small VPS; LLM spend capped by keeping the daily summary short and using a low-cost model |
| Code quality | RuboCop clean; RSpec coverage on billing, alert rules, OCPP handlers and MCP tools |

## Testing and demo plan

All testing uses simulated chargers, because no hardware is needed: an open-source OCPP 1.6 charge point simulator from GitHub, plus a small Ruby script that runs many chargers at once.

### Test scenarios

| Scenario | How to trigger it | Expected result |
| --- | --- | --- |
| Charger boots | Start the simulator | Charger shows Available on the dashboard |
| Normal session | Simulator: Authorize, StartTransaction, MeterValues, StopTransaction | Live energy graph, then a correct bill |
| Repeated message | Send the same StartTransaction twice | One session; both replies carry the same transaction ID |
| Blocked customer | Use a blocked tag | Authorize returns Blocked; no session |
| Charger goes offline | Kill the simulator process | Offline as soon as the socket closes; Slack alert within 2 minutes |
| Charger goes silent | Keep the socket open but send nothing | Offline within 2 minutes; Slack alert |
| Fault | Send StatusNotification with a fault code | Charger shows Faulted; alert raised |
| Stuck session | Keep the session open but stop sending energy | Session flagged stuck after 10 minutes |
| Remote reset | Click Reset in the console | Charger receives Reset; status changes from Sending to Accepted without a page reload; result logged |
| Command timeout | Send Reset to a simulator that never answers | Command shows Timed out after 30 seconds |
| AI read | Ask Claude “Which chargers are offline?” | Correct list from live data |
| AI action | Ask Claude to reset a charger, then approve it in the console | Pending action; runs only after approval; Claude reports the result; audited |
| AI action expires | Ask Claude to reset a charger and approve nothing | Expired after 5 minutes; nothing sent to the charger |
| AI permissions | Use a Viewer token to reset | Permission error |

### Automated tests

- RSpec unit tests for billing, alert rules and stuck-session detection
- Specs for every OCPP message handler, using recorded sample messages, each sent twice to prove it is idempotent
- Specs for each MCP tool, including role checks, approval and expiry
- A “chaos” script for demos that randomly causes faults, disconnects and stuck sessions
- Manual MCP testing with MCP Inspector, then Claude Desktop

### Demo deliverables

- Public GitHub repo with a README, an architecture diagram and setup steps
- Live URL with a read-only demo login
- A 2–3 minute video: chargers connect, a fault happens, an alert fires, Claude explains it and resets the charger after approval

## Milestones

Phases have an order, not dates. The order is in the [build plan](BUILD_PLAN.md). Advanced features (load management, payments, webhooks) start only after the MVP is live.

## Risks and open questions

### Risks

| Risk | Impact | Mitigation |
| --- | --- | --- |
| Learning Rails and OCPP at the same time | Progress stalls | Start with Rails basics only; use the simplest OCPP flow first |
| The simulator behaves differently from real chargers | Bugs hidden | Follow the OCPP 1.6 spec strictly; test with two different simulators |
| The gateway and Rails get out of sync | Lost messages or status | Redis Streams with acknowledgements; idempotent handlers; a disconnect event when a socket closes |
| AI takes a wrong action | Charger reset by mistake | Approval step, role checks and audit log (AI-2 to AI-4) |
| LLM API cost or outage | Daily summary missing | Short prompts, a cheap model, retry once, skip quietly on failure |
| Scope creep | MVP not finished | Advanced items start only after the MVP is deployed |

### Design gaps (settled)

All the proposals below are accepted.

| Gap | Why it matters | Proposal |
| --- | --- | --- |
| Heartbeat interval is not set | A silent charger is caught after 2 intervals plus up to 60 s until the next job. At 30 s that uses the full 2 minutes; at 60 s it misses the target | 20 s, which gives 100 s at worst and leaves time to send the alert |
| SuspendedEV and SuspendedEVSE have no place in FR-2.2 | OCPP 1.6 chargers send them when a full car or the charger pauses energy | Add both to the console, and do not flag SuspendedEV as stuck |
| UnlockConnector does not answer Accepted or Rejected | It answers Unlocked, UnlockFailed or NotSupported | Store Unlocked as Accepted and the other two as Rejected, and keep the charger’s own answer beside it |
| Unknown ID tags have no answer in FR-4.2 | OCPP has a separate value for them, Invalid | Return Invalid for a tag that is not in the database |
| Rails misses the 5 s reply limit | The charger is left waiting | The gateway answers with a CALLERROR (InternalError) and the message stays on the stream for Rails to process |

The OCPP values were checked against the [OCPP 1.6 enums in Mobility House’s open-source library](https://github.com/mobilityhouse/ocpp/blob/master/ocpp/v16/enums.py).
