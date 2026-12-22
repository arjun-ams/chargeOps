# P2-08 plan: 20 chargers, browser tests, end of Phase 2

Status: **built, without Part 2.** Arjun declined the testing gems, so there are no browser tests.

## Goal
The whole network runs, the main journeys are tested in a real browser, and Phase 2's "Done when"
is shown to you.

## Part 1: 20 chargers
One simulator container cannot do it: its `--cp-count` option gives every charger the same
password. Running 20 containers would use about 1.6 GB of memory.

So: a **small Ruby script**, as the PRD describes, that runs many chargers in one process.
- `bash simulator/fleet.sh` starts 19 chargers; KR-12 stays on the current simulator, so the two
  together make your 20 (KR-08 to 15, IN-01 to 06, WF-01 to 06).
- Each one logs in with its own password (same method as KR-12), boots and sends heartbeats.
- Now and then a car arrives: card tap, start, a reading every 10 seconds, stop. About a third of
  the chargers are busy at any time.
- A lost connection is retried, with a growing wait.
- QA test chargers are left alone.

It sets the 19 chargers' passwords in your local database (development only, with an audit row
each).

| File | Job |
| --- | --- |
| `simulator/fleet/charger.rb` | One pretend charger |
| `simulator/fleet/fleet.rb` | Starts them all |
| `simulator/fleet.sh` | Sets passwords and runs it |
| `compose.yml` | A `fleet` service, off unless you start it |

It uses `async` and `async-websocket`, which the gateway already uses.

## Part 2: browser tests (not done)
Declined. Journeys are checked by hand in a browser instead.

## Part 3: close Phase 2
- A test that sends the same StartTransaction twice through gateway, consumer and database.
- With all chargers running: check the screens, memory and that no message failed.
- Show you the "Done when": stop a charger and its tile turns offline without a refresh; a repeated
  start still gives one session. Then **wait for your OK** before Phase 3.

The recorded-message tests, each sent twice, were already written with tasks 3 and 5.

## Where things are stored
No new tables. The fleet produces ordinary sessions and readings in your local database.

## Not in this task
Random faults and disconnects for demos (the "chaos" script, later), bills and alerts (Phase 3).
