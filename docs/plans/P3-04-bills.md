# P3-04 plan: bills

Status: **waiting for Arjun's OK. No code yet.**

## Goal
Every finished charge gets exactly one bill, automatically.

## What you will see
- The session page gains a **Bill** card when a charge ends: energy, price per kWh, energy
  amount, fee and total. It appears without a refresh.
- The charger page's recent sessions show the amount.
- A charge that cannot be billed says why.

## When a bill is made
| How the charge ended | Bill |
| --- | --- |
| Normal stop | Yes, at the end reading |
| Stop never arrived | Yes, at the last reading, marked for a check |
| Its real stop arrives later | The same bill is corrected, never a second one |
| End reading lower than start | No bill, marked for a check |
| Refused card | No bill |

## The sum
`Billing::Amount`, already used by the live page:
`round(Wh x paise per kWh / 1000) + fee`, with the price copied at the start.
Example: 12.5 kWh x ₹18 = ₹225, plus ₹20 = **₹245**.

## Logic
1. A new service, `Billing::CreateBill`, works out the amount and saves the bill.
2. `StopTransaction` and `ChargingSessions::CloseUnfinished` call it **in the same database
   transaction** that closes the session. Both are saved, or neither is.
3. A repeated stop finds the bill already there and changes nothing.

## Where it is stored
A new `bills` table, exactly as in DATABASE_DESIGN. Postgres itself refuses a second bill for a
session, and a total that is not energy amount plus fee.

## Charges that already ended
They have no bill. A one-off command, `bin/rails billing:backfill`, bills them by the same
rules. It only adds rows and is safe to run twice.

## Rails idea
A *transaction* is Prisma's `$transaction`: everything inside is saved together or not at all.

## Checks
Tests: the ₹245 example, a price changed mid-charge, a stop sent twice, a late stop, a wrong
meter, a refused card, the backfill run twice. In the browser: stop a charge and watch the bill
appear.

No new gems.

## Not in this task
Session list, customer history, the review list, GST, payments and PDF invoices.
