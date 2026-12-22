# P2-06 plan: offline check and timed jobs

Status: **confirmed by Arjun and built.** See the task file.

## Goal
A charger that goes silent without disconnecting is shown offline. A closed connection already does
this at once; this catches the rest, such as a crashed gateway or a frozen charger.

## The check, every minute
1. **Is the consumer keeping up?** If the oldest unhandled message in `ocpp:inbound` is more than
   10 seconds old, or Redis cannot be reached, stop and log "consumer is behind". The chargers are
   not to blame.
2. Every online charger with nothing received for **more than 40 seconds** (two missed
   heartbeats) is marked offline, with a diary row.
3. Copy the charger password hashes to Redis again, in case an earlier copy failed.

The next message from that charger's current connection marks it online again (already built).
Worst case, a silent charger shows offline after about 100 seconds.

## Every night at 03:00
Delete meter readings older than **90 days**, 5,000 at a time. Sessions keep their totals, and
nothing else is deleted.

## The session that never ends *(extra, agreed)*
If a "stop" is lost and nobody else uses that plug, the session stays open for ever. Suggestion,
in the same minute job: close it when the plug has reported **Available for 10 minutes** and the
energy has not risen since. Same result as the existing rule: last reading, `missing_stop`. If the
real "stop" arrives later, it replaces the estimate. SYSTEM_DESIGN only closes such a session when
the next charge starts, so this adds to the design.

## Where things are stored
Existing tables and columns only. Solid Queue keeps the schedule and job history in Postgres.

## Code

| File in `web/` | Job |
| --- | --- |
| `app/jobs/offline_check_job.rb` | Runs the steps above |
| `app/jobs/delete_old_readings_job.rb` | The nightly delete |
| `app/services/network/mark_silent_offline.rb` | Finds and marks silent chargers |
| `app/services/ocpp/backlog.rb` | Is the consumer keeping up? |
| `app/services/charging_sessions/close_abandoned.rb` | The extra rule, if you agree |
| `config/recurring.yml` | The timetable, for development and production |

A Solid Queue recurring job is like `@Cron` in NestJS. The `worker` container runs it, and needs a
restart after code changes.

## Tools
Solid Queue, Active Job, Redis. No new gems, no database changes.

## Tests
- Silent for 41 seconds: offline. For 39: still online.
- Consumer behind, or Redis down: nobody marked.
- Running twice adds no second diary row.
- Readings of 91 days go, 89 stay.
- Abandoned session closed; a charging or recently freed plug left alone.
- By hand: freeze the simulator (`docker compose pause simulator`) and watch KR-12 go offline.

## Not in this task
The 10-minute "stuck session" flag and alerts (Phase 3). Screens updating by themselves (task 7).
