# P3-06 plan: review list

Status: **waiting for Arjun's OK. No code yet.**

## Goal
A to-do list of charges a person should check, which gets shorter as they are checked.

## What ends up on it
| Reason | What happened | Bill |
| --- | --- | --- |
| No stop received | The charger never said the charge ended | Billed at the last reading |
| Meter went backwards | End reading lower than the start | No bill |

## What you will see
- **Review** in the Sessions page, with the number waiting: "Review (45)".
- Each row: when, customer, charger and plug, energy, amount and **why** it is there.
- Open one to see its graph and bill, with the reason in plain words.
- **Mark as checked** (Admin and Operator), with a confirm box. It leaves the list.
- A checked session shows who checked it and when.
- When nothing is waiting: "All checked".

No new menu item: the menu is already full on a phone.

## Who can see it
Everyone can look. Only Admin and Operator can mark as checked.

## Logic
1. Waiting = it has a `review_reason` and no `reviewed_at`.
2. `ChargingSessions::MarkReviewed` saves who and when, and writes the audit log. Marking twice
   changes nothing.
3. If the charger's real stop arrives after a check and changes the figures, the session goes
   back on the list.

## Database change (needs your OK)
The design has no way to record that a check was done, so I would add two columns to
`charging_sessions`, and update DATABASE_DESIGN.md:

| Column | What it holds |
| --- | --- |
| `reviewed_at` | When it was checked; empty while waiting |
| `reviewed_by_id` | The person who checked it |

`review_reason` stays, so the history of why is never lost.

## Rails idea
A *member route* is an action on one record, like `PATCH /sessions/:id/review` in NestJS.

## Checks
Tests: what is listed, marking by each role, marking twice, the audit entry, a late stop
putting it back. In the browser: mark one and see the count drop.

No new gems.

## Not in this task
Changing a bill, refunds, notes, and marking many at once.
