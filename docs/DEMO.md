# ChargeOps demo script (about 15 minutes)

**Do** = what you click. **Say** = your words. **If asked** = a technical point for the product manager.

## Before you start (5 minutes)
- [ ] Demo copy running at http://localhost:3100. Presenting on a later day? Run
      `bash simulator/demo.sh fresh` first (Git Bash), so "last night" is really last night.
- [ ] Window 1: signed in as `operator@gmail.com`. On the Ask page press **New chat**, then go Home.
- [ ] Private window: signed in as `viewer@gmail.com`.
- [ ] Git Bash open in the ChargeOps folder.
- [ ] Do Not Disturb on, other tabs closed.

## 1. Opening (1 min)
**Say:** "A company runs EV chargers across a city. When one fails at night, someone has to notice,
find out why, fix it, and still bill every car correctly. ChargeOps does all of that in one place.
The chargers are simulated and no real money moves."

## Technology: how it is built (3 min)

**Say:** "Before the screens, here is what is underneath."

| Part | Technology | Job |
| --- | --- | --- |
| Chargers | OCPP 1.6J over WebSocket (simulated here) | Report status, energy and charges; obey commands |
| Gateway | Plain Ruby, no Rails | Holds one open connection to each charger |
| Redis | Redis Streams | Passes messages between the gateway and Rails |
| Consumer | Rails | Handles each charger message, in order |
| Web | Rails 8.1, Ruby 4.0, Hotwire, Tailwind | The screens, roles and commands |
| Worker | Rails with Solid Queue | Timed checks, alerts, briefing, AI answers |
| Database | Postgres | Everything permanent |
| AI | Gemini, with Groq as backup; seven tools, also offered over MCP | Morbis |
| Running it | Docker Compose | Each part in its own container |

```
Charger  <--OCPP/WebSocket-->  Gateway  <-->  Redis  <-->  Rails  <-->  Postgres
                                                             |
Browser  <--------- pages and live updates (WebSocket) ------+
```

**Say, a message from a charger:** "A car starts charging. The charger sends a message to the gateway.
The gateway drops it into a queue in Redis. The consumer reads it, saves it in Postgres, writes a reply
into Redis, and the gateway sends that back to the charger. Your screen updates by itself."

**Say, a command from us:** "When I press Stop, the web app checks my role and puts the command in Redis.
The gateway passes it to the charger. The charger's answer comes back the same way. A command nobody
picks up within 30 seconds is thrown away, so an old Stop can never fire later."

### Why don't chargers connect straight to Rails?
**Say:** "Two reasons."
1. "**Different language.** Rails' built-in WebSocket feature wraps messages in its own format. A charger
   speaks plain OCPP, and we can't change the charger."
2. "**We update Rails often.** If chargers were connected to it, every update would disconnect all of
   them. The gateway is small and rarely changes, so they stay connected while Rails restarts."

"So the gateway only carries messages. It makes no decisions and never touches the database."

### If asked
| Question | Answer |
| --- | --- |
| Why Redis in the middle? | Messages wait there while Rails restarts, instead of being lost |
| What if Redis stops? | The gateway tells the charger it could not take the message, and chargers are built to send charge records again |
| What if the consumer crashes halfway? | It reads the same message again; handling it twice gives the same result |
| Why only one consumer? | Messages from a charger must be handled in order; our volume is small |

## 2. Home: the 30 second view (1 min)
**Do:** Point at the morning briefing, then the energy network, then the alerts.
**Say:** "The AI writes what happened overnight and what to do first. Every charger is a tile: you can
see which are charging, which is offline (WF-05), and how much power is flowing."
**If asked:** "Screens update live over a WebSocket. Nobody refreshes."

## 3. A live charge (2 min)
**Do:** **Sessions** → a row marked **Charging** → watch it for a few seconds → **Stop charging** →
confirm → scroll down to the **Bill**.
No row says Charging? **Chargers** → an Available one → **Start charging**.
**Say:** "Energy and cost as they happen. The operator can stop it from here. It asks first, waits for
the charger to agree, then makes the bill: energy times price, plus the session fee."
**If asked:** "Chargers speak OCPP 1.6J, the industry standard. The price is copied when the charge
starts, so changing it never alters a running bill. Money is stored in whole paise."

## 4. When data goes missing (1 min)
**Do:** **Sessions** → **Review (3)**.
**Say:** "Sometimes a charger never reports that a charge ended. We bill the last reading and ask a
person to check it, instead of guessing silently."

## 5. Something breaks, live (2 min)
**Do:** In Git Bash: `bash simulator/demo.sh fault`. Go **Home**: KR-12 turns to Fault and the bell
counts it. On that alert press **Explain this**.
**Say:** "A charger just failed. Within seconds we know, and the assistant says what happened, the
likely cause and what to try."
**Do:** `bash simulator/demo.sh clear`
**If asked:** "Chargers often send the same message twice on a bad connection. Every message handler
gives the same result the second time, so nobody is billed twice."

## 6. Morbis, the assistant (3 min)
**Do:** On the Ask page, one at a time. Wait for each answer.
1. `Which chargers are offline?`
2. `What is today's total revenue?`
3. `Why did KR-12 fail last night?`
4. `Restart KR-12` → a card appears → **Approve restart** (within 5 minutes).

**Say:** "It answers from our own data and links to the source. It cannot restart anything by itself:
it asks, and a person approves."
**If it says a fault *caused* the dropout:** "Likely, but the data only shows both happened."
**If asked:** "It uses seven tools. Outside AI apps such as Claude can use the same ones (MCP). If one
AI service is unavailable, a backup takes over."

## 7. Control and trust (1 min)
**Do:** Private window (viewer) → Ask → `Restart KR-12`: it politely refuses. Back in window 1 →
**Audit log**.
**Say:** "Roles decide who can act, and every change is recorded, including what the AI did."

## 8. Close (1 min)
**Say:** "It is built with Ruby on Rails, Postgres and Redis. Next: a driver scans a QR code, pays and
charges; then sharing power across a site; then maps and reports."
**If asked:** "A separate small gateway holds the charger connections, so restarting the web app does
not disconnect chargers. There are about 300 automated tests."

## Likely questions
| Question | Answer |
| --- | --- |
| Does it work with real chargers? | It speaks the standard protocol; tested with simulators only so far |
| Is it online? | Not yet; it runs on this computer |
| Payments? | Next: QR code and test payments with Razorpay |
| AI cost? | Free plans with daily limits today; a paid plan for real use |
| Email or Slack alerts? | Inside the app only for now |

## If something goes wrong
- AI slow or failing: "The free plan is limited." Show the tables and alerts instead, move on.
- A page looks stuck: reload it.
- After the demo: `bash simulator/demo.sh stop` returns your everyday app.
