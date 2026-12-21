# P2-04 plan: history, session and reading tables

Status: **confirmed by Arjun and built.** See the task file.

## Goal
Somewhere to keep what happens: charger history, charging sessions and meter readings. Columns are
exactly as in DATABASE_DESIGN.

## The tables

**`charger_events`: the charger's diary.** Charger, plug (optional), kind (boot, online, offline,
status), status and error codes, time. Answers "why did KR-12 keep failing last night?".

**`charging_sessions`: one car, one charge.** Plug, customer, card code, status (active, completed,
rejected), start and end times, start, latest and end readings in Wh, price per kWh and fee in
paise, when energy last rose, stop and review reasons. Its ID is the OCPP transaction number.

**`meter_values`: readings during a charge.** Session, time, energy in Wh, power in W.

## Rules Postgres enforces
They hold even if our Rails code has a bug.

| Rule | Stops |
| --- | --- |
| Plug + card + start time is unique | A repeated start making two sessions |
| One active session per plug | Two cars on one plug |
| Session + time is unique | The same reading saved twice |
| Status and kind accept only listed values | Typing mistakes |
| Links must point at real rows | A session for a plug that does not exist |

Indexes: history by charger and time, sessions by plug and start time, readings by time.

## Logic in this task
The messages that fill sessions and readings arrive in task 5. This task fills the diary for what
already works:

| When | Row |
| --- | --- |
| Charger goes from offline to online | `online` |
| Charger goes from online to offline | `offline` |
| BootNotification | `boot` |

Only real changes are written, and a message read twice adds one row. The time is when the gateway
received it.

## Code

| File | Job |
| --- | --- |
| Three migrations in `web/db/migrate/` | Create the tables |
| `web/app/models/charger_event.rb`, `charging_session.rb`, `meter_value.rb` | Allowed values and links |
| `web/app/models/charger.rb`, `connector.rb`, `customer.rb` | The other side of each link |
| `web/app/services/ocpp/presence.rb`, `handlers/boot_notification.rb` | Write the diary |

A Rails model link (`has_many`, `belongs_to`) is like a relation in a Prisma schema.

## Tools
Rails migrations and Active Record, Postgres. No new gems.

## Tests
- Each rule above: the bad row is refused by Postgres itself.
- The diary: one row per real change, none for a repeated message.
- By hand: restart and stop the simulator, then read the rows.

## Not in this task
Creating sessions and saving readings (task 5), showing history on a screen, and the nightly job
that deletes readings older than 90 days. I suggest that job goes with the offline check (task 6),
which sets up timed jobs.
