# P2-05 plan: the other five messages

Status: **waiting for Arjun's OK. No code yet.**

## Goal
A full charge is recorded: plugged in, card tapped, started, measured, stopped. Sending any message
twice gives the same result.

## The visit, message by message

| Message | Saves | Reply |
| --- | --- | --- |
| StatusNotification | Status and error code. Connector 0 is the whole charger, 1 to 4 a plug. A diary row only when it changes | Empty |
| Authorize | Nothing | Accepted, Blocked, or Invalid for an unknown card |
| StartTransaction | A session with card, customer, start reading and a copy of the price | Transaction ID and card status |
| MeterValues | One reading; moves the session's latest reading up | Empty |
| StopTransaction | End reading, end time and reason; status completed | Empty |

## Logic

**Start**
1. Same plug, card and start time already saved? Return that session.
2. Otherwise, if the plug still has an active session, close it at its last reading and set
   `review_reason`: its stop never arrived.
3. Look up the card. Blocked or unknown: save the session as `rejected` and say so in the reply.
4. Copy the site's price and create the session.

**Meter values**
- The session is found by transaction ID and must belong to this charger.
- kWh becomes Wh and kW becomes W, kept as whole numbers.
- The latest reading only goes up. "Energy last rose" changes only when it does.
- The same reading at the same time is skipped.
- No matching session, or no transaction ID: logged and ignored.

**Stop**
- Closes the active session. A second stop changes nothing.
- End reading lower than the start: completed, marked for review.
- A rejected session stays rejected.
- Unknown transaction ID: logged, empty reply, so the charger does not keep resending.
- **Late stop** for a session closed in step 2 of Start: the real end reading and time replace
  the estimate, and the review mark stays. *(my suggestion, needs your OK)*

**Unknown plug number:** a status is logged and ignored; a start is answered `Invalid` with
transaction ID 0 and no session.

## Where things are stored
The tables from task 4, plus the status columns on `chargers` and `connectors`. No database
changes. Redis is used as before.

## Code

| File in `web/app/` | Job |
| --- | --- |
| `services/ocpp/handlers/status_notification.rb` | Status and diary |
| `services/ocpp/handlers/authorize.rb` | Card check |
| `services/ocpp/handlers/start_transaction.rb` | Creates the session |
| `services/ocpp/handlers/meter_values.rb` | Saves readings |
| `services/ocpp/handlers/stop_transaction.rb` | Closes the session |
| `services/ocpp/card_check.rb` | Shared by Authorize and Start |
| `services/charging_sessions/close_unfinished.rb` | The missing-stop rule |

`simulator/visit.sh` plays one charge on the running simulator, for trying it by hand.

## Tools
Rails, Active Record, the existing consumer. No new gems.

## Tests
- Each handler with a message recorded from the simulator, **sent twice**.
- Blocked and unknown cards, missing stop, late stop, meter going backwards, kWh input, another
  charger's transaction ID.
- By hand: run a visit, then read the session and readings from the database.

## Not in this task
Bills and fault alerts (Phase 3), live screen updates (task 7), offline check (task 6).
