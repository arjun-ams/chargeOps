# ChargeOps

Run a network of electric-vehicle chargers from one screen: see what is happening, fix what breaks,
bill every charge, and ask an AI assistant about it.

> A portfolio project. All chargers are **simulated** and **no real money moves**.

## The business side

### The problem
A company with about 20 chargers across a city meets the same trouble every day. A charger goes
offline and nobody notices. A charge gets stuck. A customer disputes a bill. Finding out why means
digging through logs.

### What ChargeOps does
| Need | What you get |
| --- | --- |
| Know what is happening | A live view of every site and charger, without refreshing |
| Hear about trouble early | Alerts for offline, faulted and stuck chargers |
| Fix it remotely | Start, stop, restart or unlock from the browser |
| Bill correctly | A bill for each finished charge; doubtful ones are flagged for a person |
| Understand the night | A morning briefing: what happened and what to do first |
| Ask in plain words | **Morbis**, the assistant: "Why did KR-12 fail last night?" |
| Stay in control | Roles, approval for AI actions, and a log of every change |

### Who uses it
| Role | Can do |
| --- | --- |
| Admin | Everything, including sites, chargers and prices |
| Operator | Watch, handle alerts, send commands, approve or decline what the AI asks for |
| Viewer | Look and ask; change nothing |

A driver (the customer) starts a charge with an RFID card and is billed for it.

### Why it matters
- Less downtime, because a failed charger is seen in minutes, not days.
- Fewer billing disputes, because the price is fixed when the charge starts and readings are kept.
- Less skill needed to investigate, because the assistant answers from the company's own data.

## The technical side

### Architecture
```mermaid
flowchart LR
  C[Chargers] <-->|OCPP 1.6J over WebSocket| G[Gateway<br/>plain Ruby]
  G <--> R[(Redis)]
  R <--> CO[Consumer]
  W[Web] --> R
  CO --> P[(Postgres)]
  W <--> P
  WK[Worker] <--> P
  B[Browser] <-->|pages and live updates| W
  WK --> AI[Gemini or Groq]
  M[AI apps] -->|MCP| W
```

| Part | Technology | Job |
| --- | --- | --- |
| Gateway | Ruby with `async-websocket`, Falcon | Holds one connection to each charger and passes messages |
| Queue | Redis Streams | Carries messages between the gateway and Rails |
| Consumer | Rails | Handles charger messages one at a time, in order |
| Web | Rails 8.1, Ruby 4.0, Hotwire, Tailwind, ViewComponent, Pundit | Screens, roles, commands, MCP server |
| Worker | Solid Queue | Timed checks, alerts, briefing, AI answers |
| Database | Postgres | Everything permanent |
| AI | RubyLLM, Gemini with Groq as backup | Morbis, using the same tools as the MCP server |
| Running it | Docker Compose | One container for each part |

### Why chargers do not connect straight to Rails
- **Different format.** Rails' Action Cable wraps messages in its own format. A charger sends plain
  OCPP, and we cannot change the charger.
- **Frequent updates.** If chargers were connected to Rails, each update would disconnect them all.
  The gateway rarely changes, so they stay connected while Rails restarts.

### A message's journey
1. A charger sends a message to the gateway.
2. The gateway adds it to a Redis stream.
3. The consumer reads it, saves it in Postgres, and writes the reply to Redis.
4. The gateway sends that reply to the charger.
5. Open screens update over a WebSocket.

A command (such as Stop) goes the other way: Web checks the role, puts it in Redis, and the gateway
sends it on.

### Rules that keep it reliable
- The gateway makes no decisions and never touches the database.
- A message that arrives twice gives the same result, so nobody is billed twice.
- A command not delivered within 30 seconds is dropped, so an old Stop never fires late.
- Money is stored in whole paise and energy in whole Wh.
- Passwords and tokens are stored only as hashes.
- The AI never restarts a charger by itself; a person approves it.

## Run it on your computer
You need Docker Desktop and Git. Ruby is not needed.

```bash
git clone https://github.com/arjun-ams/chargeOps.git
cd chargeOps
docker compose up
```

In a second terminal, create sample data (it prints the sign-in password once) and start the
simulated chargers (Git Bash on Windows):

```bash
docker compose run --rm web bin/rails db:seed
bash simulator/fleet.sh
```

Open http://localhost:3100 and sign in as `admin@gmail.com`, `operator@gmail.com` or
`viewer@gmail.com`.

**For the AI features**, put a free key in a `.env` file (never commit it), then run
`docker compose up -d` again:

```
GEMINI_API_KEY=your-key
GROQ_API_KEY=your-backup-key
```

**Demo mode** gives a separate database with two weeks of history: `bash simulator/demo.sh`.
The talk that goes with it is in [docs/DEMO.md](docs/DEMO.md).

## Checks
```bash
docker compose run --rm web bundle exec rspec
docker compose run --rm web bin/rubocop
docker compose run --rm web bin/brakeman
docker compose run --rm web bundle exec bundler-audit check --update
```
GitHub Actions runs checks on every push to `master`.

## Where it stands
**Built:** charger connections, live screens, remote commands, billing, alerts, roles and audit log,
the MCP server, Morbis, the morning briefing and the demo mode.

**Not yet:**
- Not deployed; it runs locally.
- Not tried with real chargers.
- No payments, and alerts stay inside the app (no email or Slack).
- No browser tests, and the 20 AI test questions are still to be written.
- The MCP server has not yet been tried from Claude.
- Free AI plans have small daily limits.

**Planned:** scan a QR code to pay and charge, power sharing within a site, maps and reports, a
public API.

## Documents
[Product requirements](docs/PRD.md) · [System design](docs/SYSTEM_DESIGN.md) ·
[Database design](docs/DATABASE_DESIGN.md) · [Build plan](docs/BUILD_PLAN.md) ·
[Decisions](docs/decisions) · [Status](docs/tracking/STATUS.md)
