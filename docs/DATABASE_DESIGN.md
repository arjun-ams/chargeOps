# ChargeOps database design

Dec 21, 2026 · @Arjun

ChargeOps needs 18 tables of its own in one Postgres database. The centre is `charging_sessions`: one row for every time a car charges. This doc gives the columns behind the [ChargeOps system design](https://claude.ai/artifact/MzdzDvkH6QP1RhxRVP1bZi).

## How the tables fit together

*Diagram: Every charge comes together in charging\_sessions (Table map · 18 tables)*

How to read it:

- **An arrow points to “many”.** One charger has many connectors; one session has many meter readings.
- **A plain line means one to one.** One session has one bill.
- **The dashed line is a match by card code.** It isn’t a foreign key, because a charge started with an unknown card is recorded too.

A few extra links are left out to keep the map readable. For example, commands also record which user sent them.

Rails adds a `sessions` table for staff logins, which is why ours is called `charging_sessions`. Solid Queue adds its own tables for background jobs.

## Conventions

- **Standard columns:** every table has `id`, `created_at` and `updated_at`, so they aren’t repeated below. `meter_values` keeps only `id`, because it has its own time column.
- **Required by default:** a column must have a value unless it is marked optional.
- **Whole numbers only:** energy is in Wh, power in W and money in paise. 12.5 kWh is stored as 12,500 and ₹18 as 1,800.
- **Time:** stored in UTC, as Rails does by default, and shown in IST.
- **Fixed choices:** a status is stored as readable text, and the database refuses any value outside its list.
- **Secrets:** passwords and tokens are stored only as hashes.
- **Types:** column types use Rails migration names.

## One charge, step by step

Asha charges at KR-12 with card RFID-123. The site’s price is ₹18 per kWh plus a ₹20 fee.

| Charger event | Table | What is saved |
| --- | --- | --- |
| StatusNotification: Preparing | `connectors` | status = Preparing |
|  | `charger_events` | A new history row |
| Authorize | None | Only reads `id_tags`: the card is active |
| StartTransaction | `charging_sessions` | New row 57: start\_wh = 10,000, rate = 1,800, fee = 2,000, status = active |
| MeterValues, every 10 s | `meter_values` | A new row: session 57, 10,160 Wh, 57,600 W |
|  | `charging_sessions` | latest\_wh = 10,160 |
| StopTransaction | `charging_sessions` | end\_wh = 22,500, status = completed |
|  | `bills` | New row: 12,500 Wh, 22,500 + 2,000 = 24,500 paise (₹245) |

### Events that aren’t part of a charge

| Event | Tables it changes |
| --- | --- |
| Charger connects | `chargers` (online, connection ID), `charger_events` |
| BootNotification | `chargers` (vendor, model, firmware), `charger_events` |
| Heartbeat | `chargers` (last seen) |
| StatusNotification: Faulted | `connectors`, `charger_events`, and opens a row in `alerts` |
| Charger disconnects | `chargers` (offline), `charger_events`; `alerts` if not back in 60 s |
| Charger answers a command | `commands` |

## Sites and chargers

### sites

A place with one or more chargers.

| Column | Type | What it holds |
| --- | --- | --- |
| name | string | Unique, such as Koramangala |
| address | text |  |
| power\_limit\_w | integer, optional | The site’s maximum power, used later for load management |

### tariffs

The price at a site. Each site has exactly one.

| Column | Type | What it holds |
| --- | --- | --- |
| site\_id | reference to sites | Unique |
| rate\_paise\_per\_kwh | integer | 1,800 means ₹18 per kWh |
| session\_fee\_paise | integer | Default 0 |

### chargers

One physical machine.

| Column | Type | What it holds |
| --- | --- | --- |
| site\_id | reference to sites |  |
| identity | string | Unique name used in the connection URL, such as KR-12 |
| password\_digest | string | Hash of the charger’s login password |
| max\_power\_w | integer | 60,000 means 60 kW |
| vendor, model, serial\_number, firmware\_version | string, optional | Filled in by BootNotification |
| online | boolean | Default false |
| connection\_id | uuid, optional | The current connection; events from older ones are ignored |
| last\_seen\_at | datetime, optional | When the gateway last received a message |
| status, error\_code | string | State of the machine as a whole; error\_code is optional |

OCPP uses connector number 0 to mean the whole charger. Those status messages are saved here, not in `connectors`.

### connectors

One plug on a charger.

| Column | Type | What it holds |
| --- | --- | --- |
| charger\_id | reference to chargers |  |
| number | integer | 1, 2 and so on; unique within a charger |
| status | string | One of the 9 OCPP statuses |
| error\_code | string, optional | Such as GroundFailure |
| status\_changed\_at | datetime, optional |  |

Offline is not stored here. The console shows it whenever the charger’s `online` is false, and the last real status is kept.

### charger\_events

The history of each charger. The other tables only show how things are now, so without this one nobody could answer “Why did KR-12 keep failing last night?” or work out uptime.

| Column | Type | What it holds |
| --- | --- | --- |
| charger\_id | reference to chargers |  |
| connector\_id | reference to connectors, optional | Empty when it is about the whole charger |
| kind | string | boot, online, offline or status |
| status, error\_code, vendor\_error\_code | string, optional | Filled in for status changes |
| occurred\_at | datetime |  |

A status is saved only when it changes, so this table stays small.

## Customers and charging

### customers

The person who pays.

| Column | Type | What it holds |
| --- | --- | --- |
| name | string |  |
| email, phone | string, optional |  |

### id\_tags

A charging card or app ID. One customer can have several.

| Column | Type | What it holds |
| --- | --- | --- |
| customer\_id | reference to customers |  |
| code | string, up to 20 characters | Unique; always saved in capitals |
| status | string | active or blocked |

OCPP treats `rfid-123` and `RFID-123` as the same card. Saving every code in capitals stops one card from existing twice.

### charging\_sessions

One car, one charge. Its `id` is the transaction ID given to the charger.

| Column | Type | What it holds |
| --- | --- | --- |
| connector\_id | reference to connectors |  |
| customer\_id | reference to customers, optional | Copied at the start; empty for an unknown card |
| id\_tag\_code | string | The card code the charger sent |
| status | string | active, completed or rejected |
| started\_at | datetime | The charger’s own start time |
| ended\_at | datetime, optional | Empty while charging |
| start\_wh | bigint | Meter reading at the start |
| latest\_wh | bigint | Newest reading, used for the live screen |
| end\_wh | bigint, optional | Final reading |
| energy\_increased\_at | datetime | When the reading last went up; 10 minutes without a rise means stuck |
| rate\_paise\_per\_kwh, session\_fee\_paise | integer | Copied from the tariff at the start |
| stop\_reason | string, optional | From the charger, such as EVDisconnected |
| review\_reason | string, optional | Filled in when a person should check this session |
| reviewed\_at | datetime, optional | When a person checked it; empty while it waits |
| reviewed\_by\_id | reference to users, optional | Who checked it |

Three values are copied on purpose: the customer, the rate and the fee. If a card is given to someone else or a price changes later, old sessions stay correct.

### meter\_values

One reading during a charge.

| Column | Type | What it holds |
| --- | --- | --- |
| charging\_session\_id | reference to charging\_sessions |  |
| measured\_at | datetime | Unique within a session |
| energy\_wh | bigint | The charger’s total meter reading |
| power\_w | integer, optional | Power at that moment, for the graph |

Chargers may send energy in Wh or kWh. Rails converts it to Wh before saving.

### bills

The amount for one finished charge.

| Column | Type | What it holds |
| --- | --- | --- |
| charging\_session\_id | reference to charging\_sessions | Unique |
| customer\_id | reference to customers |  |
| energy\_wh | bigint | End reading minus start reading |
| rate\_paise\_per\_kwh | integer |  |
| energy\_paise | integer | Energy × rate, rounded to a whole paisa |
| fee\_paise | integer |  |
| total\_paise | integer | Must equal energy\_paise + fee\_paise |

## Commands and alerts

### commands

Everything we ask a charger to do.

| Column | Type | What it holds |
| --- | --- | --- |
| charger\_id | reference to chargers |  |
| connector\_id | reference to connectors, optional | For start and unlock |
| charging\_session\_id | reference to charging\_sessions, optional | For remote stop |
| requested\_by\_id | reference to users | Who asked |
| source | string | console or ai |
| kind | string | remote\_start, remote\_stop, reset or unlock\_connector |
| payload | jsonb | Extra details, such as Soft or Hard |
| message\_id | uuid | Unique; matches the charger’s answer to this command |
| status | string | sending, accepted, rejected or timed\_out |
| charger\_answer | string, optional | The charger’s exact word, such as NotSupported |
| expires\_at | datetime | 30 seconds after it was created |
| answered\_at | datetime, optional |  |

### pending\_actions

A reset that the AI assistant asked for and a person must approve.

| Column | Type | What it holds |
| --- | --- | --- |
| charger\_id | reference to chargers |  |
| requested\_by\_id | reference to users | Whose token the AI used |
| kind | string | reset |
| payload | jsonb | Soft or Hard |
| reason | text | Why the AI asked for it |
| status | string | pending, approved, declined or expired |
| expires\_at | datetime | 5 minutes after it was created |
| approved\_by\_id | reference to users, optional |  |
| approved\_at | datetime, optional |  |
| command\_id | reference to commands, optional | Unique; filled in on approval |

### alerts

A problem that needs attention.

| Column | Type | What it holds |
| --- | --- | --- |
| charger\_id | reference to chargers, optional | Empty for consumer\_behind |
| connector\_id | reference to connectors, optional |  |
| charging\_session\_id | reference to charging\_sessions, optional | For a stuck session |
| kind | string | offline, fault, stuck\_session or consumer\_behind |
| error\_code | string, optional | For a fault |
| opened\_at | datetime |  |
| notified\_at | datetime, optional | When Slack or email was sent |
| acknowledged\_at, acknowledged\_by\_id | optional | Who said “I’ve seen it”, and when |
| resolved\_at | datetime, optional | Filled in when the problem goes away |

Unread is per person: an alert is unread for a user when it opened after `users.alerts_seen_at`, the
last time they opened the bell.

Acknowledged and resolved are different. An operator can acknowledge an offline alert while the charger is still offline.

## Users and records

### users

Staff who use the console. Rails’ login generator creates this table; we add `name` and `role`.

| Column | Type | What it holds |
| --- | --- | --- |
| email\_address | string | Unique |
| password\_digest | string |  |
| name | string |  |
| role | string | admin, operator or viewer; default viewer |

### api\_tokens

A personal token that lets Claude act as this user.

| Column | Type | What it holds |
| --- | --- | --- |
| user\_id | reference to users |  |
| name | string | Such as “My laptop” |
| token\_digest | string | Unique hash; the real token is shown once |
| last\_used\_at, expires\_at, revoked\_at | datetime, optional |  |

### audit\_logs

Who did what. Rows are only added, never changed.

| Column | Type | What it holds |
| --- | --- | --- |
| user\_id | reference to users, optional | Empty when the system did it |
| source | string | console, ai or system |
| action | string | Such as tariff.updated or mcp.charger\_status |
| subject\_type, subject\_id | string and bigint, optional | The record it was about |
| details | jsonb | Inputs, result, old and new values |

### daily\_summaries

| Column | Type | What it holds |
| --- | --- | --- |
| day | date | Unique |
| stats | jsonb | The numbers given to the AI, so its text can be checked |
| body | text | The summary |
| llm\_model | string |  |
| posted\_at | datetime, optional | When it went to Slack |

### failed\_messages

Charger messages that failed 3 times and were set aside.

| Column | Type | What it holds |
| --- | --- | --- |
| stream\_entry\_id | string | Unique; its ID in Redis |
| charger\_identity | string | Such as KR-12 |
| action | string | Such as MeterValues |
| payload | jsonb | The original message |
| error | text |  |
| resolved\_at | datetime, optional |  |

## Rules the database enforces

These rules hold even if the Rails code has a bug. Each one was tried in a real Postgres engine, and the bad row was refused.

| Rule | What it prevents |
| --- | --- |
| `charging_sessions`: connector + card code + start time is unique | A repeated start creating a second session |
| `charging_sessions`: only one active row per connector | Two cars charging on one plug |
| `bills`: one per session | Billing twice |
| `bills`: total = energy + fee | A bill that doesn’t add up |
| `meter_values`: session + time is unique | Saving the same reading twice |
| `alerts`: one open row per charger, connector and kind | 20 alerts for one problem |
| `pending_actions`: approved needs a user and a command | An AI action with no approver |
| `id_tags`: code must be in capitals | One card saved twice |
| Every status column accepts only its listed values | Typing mistakes such as “Chargng” |

The same test confirmed the example bill. After the site’s price was changed in the middle of a charge, the bill was still 24,500 paise (₹245).

### When a charger never sends a stop

If a connector starts a new session while an old one is still active, Rails first closes the old one. It is billed at its last reading, and `review_reason` is set so that a person can check it.

## Indexes, growth and clean-up

Rails adds an index for every reference column, and every unique rule is also an index. These extra ones serve specific screens:

| Screen or job | Index |
| --- | --- |
| Live energy graph | `meter_values` (charging\_session\_id, measured\_at), already there from the unique rule |
| Recent sessions on a charger’s page | `charging_sessions` (connector\_id, started\_at) |
| Fault history and uptime | `charger_events` (charger\_id, occurred\_at) |
| Command history | `commands` (charger\_id, created\_at) |
| Audit log page | `audit_logs` (created\_at) and (subject\_type, subject\_id) |
| Nightly clean-up | `meter_values` (measured\_at) |

### How big it gets

Only `meter_values` grows fast. In a test with 1 million readings, each one took 164 bytes including its indexes.

- **Most it could ever hold:** 20 chargers running non-stop for 90 days = 15.6 million readings, about 2.6 GB.
- **Speed:** loading one session’s graph from the 1 million rows took about 2 ms.

### Clean-up

A nightly job deletes readings older than 90 days, in small batches. Nothing else is deleted. Sessions keep their start and end readings, so old bills can still be explained.

## Added after the MVP

The tables above don’t need to be redesigned for these. Each one only adds a column or a table.

| Feature | What it adds |
| --- | --- |
| Prepaid charging | `energy_limit_wh` on `charging_sessions`, and a `payments` table |
| Peak and off-peak prices | A `tariff_periods` table |
| Full OCPP message log | An `ocpp_messages` table |
| Public API | A table for customer API keys |

## Open points

- [x] Should a session with a missing stop be billed straight away, or wait until an admin has checked it? Decided: it is billed at its last reading and `review_reason` is set.
- [x] Do bills need GST? Decided: no GST for now. Adding it later means a tax amount on `bills` and a new total rule.
- [x] Should operators be able to decline an AI request? Decided: yes, `pending_actions` has the status `declined`.
