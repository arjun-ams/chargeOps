# P3-02 plan: remote commands

Status: **waiting for Arjun's OK. No code yet.**

## Goal
An operator can start, stop, restart and unlock a charger from its page, and watch the answer
arrive without a refresh.

## Buttons on the charger page
| Button | OCPP message | Offered when |
| --- | --- | --- |
| Start charging (pick a customer's card) | RemoteStartTransaction | A plug is free or plugged in |
| Stop charging | RemoteStopTransaction | A plug has a running session |
| Unlock plug | UnlockConnector | Any plug |
| Restart charger (Soft or Hard) | Reset | Any time it is online |

- Admin and Operator only. A Viewer sees no buttons and is refused.
- Disabled while the charger is offline. Stop and Restart ask "Are you sure?" first.
- Each command is written to the audit log.

## What happens on a click
1. Rails saves a command as **Sending** and puts it on the Redis stream `ocpp:commands`.
2. The gateway sends it to the charger. A command older than 30 seconds is dropped.
3. The charger's answer goes to `ocpp:results`.
4. The consumer saves **Accepted** or **Rejected**, and the page updates.
5. No answer in 30 seconds: **Timed out**. No automatic retry. A late answer replaces it.

"Accepted" for a start means the charger will try. The session appears when it really starts.

## Where it is stored
A new table `commands`, as already written in DATABASE_DESIGN (who asked, what, status, the
charger's exact answer, times). The page shows the latest ten.

## Parts to build
| Part | Change |
| --- | --- |
| Rails | `Commands::Send`, `Commands::Answer`, `Commands::Expire`, a policy, the buttons |
| Timeout | A Solid Queue job 30 seconds later; the every-minute job catches any it misses |
| Gateway | Read `ocpp:commands`; send only to chargers connected to it |
| Consumer | Also read `ocpp:results`, still one message at a time |
| Pretend chargers | The fleet learns to answer and act: start, stop, restart, unlock |

The KR-12 simulator should answer these already; I will check it.

To show **Timed out**, one fleet charger (WF-06) can be told to stay silent.

No new gems.

## Checks
Tests for each command: roles, offline, expired, answered twice, late answer. Gateway tests for
sending and dropping. In the browser: Reset goes from Sending to Accepted; a remote start creates
a session; WF-06 shows Timed out.

## Not in this task
Bills, the live graph page, and the AI asking for a reset (Phase 4).
