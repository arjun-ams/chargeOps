# P4-01 plan: the seven AI tools

Status: **waiting for Arjun's OK. No code yet.**

## Goal
Write the seven actions an AI may use, as plain Ruby classes with role checks. The MCP server
and Morbis will both call these same classes later.

No AI is connected in this task, so **no API key and no cost**.

## The tools
| Tool | You give | It returns | Who |
| --- | --- | --- | --- |
| `list_chargers` | site, status (both optional) | Chargers, status, last heartbeat | All |
| `charger_status` | charger, such as KR-12 | Plugs, running charge, open alerts | All |
| `fault_history` | charger, from, to | Fault codes, times and counts | All |
| `session_details` | session, or charger and date | kWh, duration, cost, card code | All |
| `site_summary` | site, date | Charges, kWh, revenue, uptime, faults | All |
| `action_status` | request number | Pending, approved, declined or expired | All |
| `reset_charger` | charger, Soft or Hard, reason | A request number. **Nothing is sent** | Admin, Operator |

## Rules every tool follows
- Checks the person's role first and refuses with a clear message.
- Checks its inputs. An unknown charger or session gives "not found", not a crash.
- Returns no names, emails or phone numbers; customers appear only as card codes.
- Writes to the audit log: who, which tool, inputs, result, source = AI.

## Logic
- One base class, `Tools::Base`, does the role check, input check and audit entry. Each tool
  only describes its inputs and does its own job.
- Read tools reuse what the screens use, such as `Billing::Amount`.
- `reset_charger` saves a request that expires in 5 minutes. The **Approve** and **Decline**
  cards are a later task, so for now a request simply expires.
- Dates mean Indian time.
- **Uptime** = the share of the day without an open offline alert. Alerts open after 60 seconds,
  so very short drops are not counted.

## Where it is stored
One new table, `pending_actions`, exactly as in DATABASE_DESIGN. The audit log already exists.

## To build
`app/tools/`, a `pending_actions` table and model. No screens and no new gems.

## Rails idea
`app/tools/` is just a folder of classes; Rails loads them by name, with no imports or module
registration like in NestJS.

## Checks
Each tool: all three roles, bad input, unknown ID, the audit entry and no personal data. Reset:
nothing reaches the charger, and the request expires.

## Not in this task
MCP server and tokens, the Ask bar, approval cards, "Explain this" and the morning briefing.
