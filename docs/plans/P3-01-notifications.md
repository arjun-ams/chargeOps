# P3-01 plan: notifications and the bell

Status: **waiting for Arjun's OK. No code yet.**

## Goal
When something goes wrong, the app says so: a bell at the top right with the number of unread
messages, and a Notifications section on Home.

## Decided by Arjun (2026-12-22)
No Slack or email for now; alerts appear only in the app. This differs from PRD FR-7.2.

## What you will see
- **Bell, top right, on every page**, with the unread count. New messages raise it without a refresh.
- **Click the bell:** the latest messages, unread ones first. Opening it marks them read and the
  count returns to 0.
- **Home:** the "Needs you" card becomes "Notifications" (latest five), so there are not two lists.
- **Notifications page:** all of them, with **Acknowledge** ("I am dealing with it").

## When a message is made
| Problem | When |
| --- | --- |
| Charger offline | Still offline after 60 seconds, so a short drop is not reported |
| Charger fault | The charger reports Faulted |
| Stuck charge | Plug says Charging but no energy added for 10 minutes |
| App falling behind | Charger messages are piling up |

One open message per problem, not one per repeat. When the problem goes away it is marked resolved.

## Read and acknowledged
- **Read** is personal: your count is 0 after you look, and others keep theirs.
- **Acknowledged** is for the team: Admin or Operator, with the name and time shown and audited.
  A Viewer can read but not acknowledge.

## Where it is stored
| Change | Detail |
| --- | --- |
| New table `alerts` | As already written in DATABASE_DESIGN |
| New column `users.alerts_seen_at` | Not in the design. Unread means "opened after this time" |

## How
- `Alerts::Open` and `Alerts::Resolve` services, called by the status and connection handlers.
- The every-minute job finds chargers offline for 60 seconds and stuck charges.
- Turbo Streams update the bell and the lists, as the live screens do.
- A Pundit policy for the role rules.
- `simulator/fault.sh` makes KR-12 report a fault, so you can see a message arrive.

No new gems.

## Checks
Tests for each rule, repeats, unread counts and roles. In the browser: stop the fleet, watch the
count rise, open the bell, see 0; then on a phone and in the dark theme.

## Not in this task
Slack, email, phone push messages, remote commands and bills.
