# P3-05 plan: session list and customer history

Status: **waiting for Arjun's OK. No code yet.**

## Goal
Find any charge: all of them in one list, or one customer's on their own page.

## What you will see
**Sessions** (new in the menu), newest first, 50 at a time with an **Older sessions** button:

| Started | Customer | Charger and plug | Energy | Amount | State |

- **State** filter: All, Charging, Finished, Refused, Needs a check.
- **Charger** filter.
- A row opens that session's page, with its graph and bill.
- On a phone each row becomes a small card.

**Customer page** gains:
- Totals: number of charges, energy, and amount billed.
- The same list, showing only their charges.

## Who can see it
Admin, Operator and Viewer. Nothing here changes data.

## Logic
1. `ChargingSessions::Search` takes the filters and returns one page of sessions, with their
   customer, charger and bill loaded together.
2. One component, `SessionListComponent`, draws the rows on both pages.
3. Totals are added up by Postgres from the `bills` table, not by loading every row.
4. The amount is the **saved bill**. A charge still running shows "Charging" with no amount.

The filters live in the address (`/charging_sessions?state=review`), so a filtered list can be
reloaded or shared.

## Where it is stored
**No database change.** It reads `charging_sessions` and `bills`.

## To build
| Part | Job |
| --- | --- |
| Route and `index` action for `/charging_sessions` | Check permission, search, show |
| `ChargingSessions::Search` | Filters and paging |
| `SessionListComponent` | The rows, no queries inside |
| Menu item | Must still fit on a phone, where there will be eight |

Paging works like the audit log. No new gems.

## Rails idea
A *scope* is a named, reusable filter, like a Prisma `where` object you can chain.

## Checks
Tests: each filter, the second page, totals, all three roles, a customer sees only their own
charges. In the browser: desktop, phone width and dark theme.

## Not in this task
Live updating of the list, date filters, export, and the review list (the next task).
