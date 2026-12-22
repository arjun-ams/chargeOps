# P3-03 plan: live session page

Status: **confirmed by Arjun and built.**

## Goal
Watch one car's charge as it happens: energy, cost and power counting up, with a graph.
Layout from `docs/design/session.html`.

## What you will see
- Who and where: customer, card, charger and plug, start time, how long.
- A large **energy** figure (kWh) with a moving ring while power flows.
- **Cost so far** and **power now**.
- A **graph** of energy over time; point at it to read a value. The same figures as a table below.
- **Stop charging** (Admin and Operator).
- When it ends: the ring stops and the page shows the final energy and amount.
- No reading for 30 seconds: movement stops and it says when the last one came.

## How you get there
A **Watch** link on a running plug on the charger page, and each row of its recent sessions.

## The cost
`round(energy in Wh x price per kWh in paise / 1000) + session fee`, in whole paise, using the
price **copied to the session when it started**. Written once (`Billing::Amount`), so the bill in
the next task uses the same sum. A refused charge costs nothing.

## Logic
1. A meter reading arrives and the consumer saves it, as now.
2. The open session page is redrawn and sent with Turbo Streams.
3. The graph is drawn from the saved readings by Rails as SVG; a small Stimulus controller adds
   the pointer read-out.

## Where it is stored
**No database change.** It reads `charging_sessions` and `meter_values`. Readings older than 90
days are deleted, so an old session shows its totals without a graph.

## To build
| Part | Job |
| --- | --- |
| Route `/charging_sessions/:id` and a policy | Any signed-in person can view |
| `ChargingSessions::Details` | Loads the session and its readings |
| `Billing::Amount` | The cost sum |
| Components for the figures and the graph | No queries inside them |

No new gems and no chart library.

## Checks
Tests for the cost (including rounding), a price changed mid-charge, roles and live updates. In
the browser: start a charge, watch it count up, stop it; phone and dark theme.

## Not in this task
Saving bills, the session list and customer history.
