# ChargeOps demo script (for a product manager, about 12 minutes)

**Do** is what you click. **Say** is in your own voice. **Tech** is one point to add if it lands well.
Run these in Git Bash, in the ChargeOps folder.

## Before they arrive
- **On the day:** `bash simulator/demo.sh fresh`, so that the history and briefing end today.
  It takes a few minutes. Afterwards: `bash simulator/demo.sh stop` returns your everyday app.
- Sign in as `operator@gmail.com`; the password is the `DEMO_PASSWORD` line in `.env`.
- Ask one AI question to be sure it answers.
- A second browser (or private window) signed in as **viewer**.
- Git Bash open in the ChargeOps folder. Zoom 100%, Do Not Disturb on, other tabs closed.
- Do not spend AI questions while rehearsing on the same day: free plans are limited.

## 1. The problem (1 min)
**Say:** "A company runs EV chargers across a city. When one fails at night, someone has to notice,
find out why, fix it, and still bill every car correctly. ChargeOps does that in one place."
"Everything here is simulated: no real chargers and no real money."

## 2. Home (1 min)
**Do:** Show Home: the network, the morning briefing, open alerts.
**Say:** "In half a minute you know what is broken, what is earning and what happened overnight."
**Tech:** "Screens update by themselves over a WebSocket. Nobody refreshes."

## 3. A live charge (2 min)
**Do:** Sessions → a row marked **Charging**. Show the live figures and graph, then **Stop charging**
and scroll to the bill. No charge running? Open an Available charger and press **Start charging**.
**Say:** "Energy and cost as they happen. An operator can stop it from here, and it asks first."
**Tech:** "Chargers speak OCPP 1.6J, the industry standard. The price is copied when the charge starts,
so a price change never alters a running bill. Money is stored as whole paise, so no rounding drift."

## 4. Money (1 min)
**Do:** Sessions → **Review (3)**: three charges from earlier where no stop arrived.
**Say:** "If a charger never reports the end, we bill the last reading and flag it for a person."

## 5. Something breaks (2 min)
**Do:** Run `bash simulator/demo.sh fault`. Show KR-12, the bell and the alert. Press
**Explain this**. Then `bash simulator/demo.sh clear`. WF-05 is already offline, if they want another.
**Say:** "The fault arrives within seconds, and the assistant says what happened, the likely cause
and what to try."
**Tech:** "A charger can send the same message twice after a bad connection. Every handler gives the
same result the second time, so nobody is billed twice."

## 6. Morbis, the assistant (3 min)
**Do:** Ask, one at a time:
1. "Which chargers are offline?"
2. "What is today's total revenue?"
3. "Why did KR-12 fail last night?"
4. "Restart KR-12" → show the approval card → **Approve**.

**Say:** "It answers from our own data, with a link to the source. It cannot restart anything by
itself: a person approves."
**Tech:** "Seven tools, the same ones an outside AI app such as Claude can use over MCP. If the main
AI is unavailable, a second one takes over."

## 7. Control and trust (1 min)
**Do:** Viewer window: ask "Restart KR-12" (refused). Back as operator or admin: Audit log.
**Say:** "Roles decide who can act, and every change is recorded, including what the AI did."

## 8. Close (1 min)
**Say:** "Built with Rails, Postgres and Redis. Next: a driver scans a QR code, pays and charges;
then power sharing across a site; then maps and reports."
**Tech:** "A small separate gateway holds the charger connections, so restarting the web app does not
drop chargers. About 300 automated tests."

## Likely questions
| Question | Honest answer |
| --- | --- |
| Real chargers? | Not yet. It speaks the standard protocol, tested with simulators |
| Is it online? | Not yet, it runs on this computer |
| Payments? | Planned (QR, test payment with Razorpay) |
| What does the AI cost? | Free plans now, with daily limits. A paid plan for real use |
| Alerts by email or Slack? | In the app only for now |

## If something goes wrong
- AI slow or failing: say "the free plan is limited", show Explain this later, carry on.
- A page looks stuck: reload it.
