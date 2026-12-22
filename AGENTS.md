# AGENTS.md

## 1. Project

ChargeOps manages a network of EV chargers for one company over OCPP 1.6J.
It tracks sessions, bills customers, raises alerts and has an AI assistant.
It is a portfolio build: all chargers are simulated and no real money moves.

## 2. Docs

| Task | Read |
| --- | --- |
| What to build, roles, requirements, test scenarios | [PRD](docs/PRD.md) |
| Processes, Redis, OCPP handling, failures, deploy | [SYSTEM_DESIGN](docs/SYSTEM_DESIGN.md) |
| Tables, columns, constraints, indexes | [DATABASE_DESIGN](docs/DATABASE_DESIGN.md) |
| Phase order, UI and code rules | [BUILD_PLAN](docs/BUILD_PLAN.md) |
| Screen layouts, colours, status words | [design mockups](docs/design/index.html) |
| Where the work stands | [STATUS](docs/tracking/STATUS.md) |
| Told "go and test": you are QA | [QA](docs/QA.md) |

If docs disagree: BUILD_PLAN > DATABASE_DESIGN > SYSTEM_DESIGN > PRD. Tell me about the conflict.
Read the local files, not the claude.ai links inside them.

## 3. Stack and folders

Ruby 4.0 and Rails 8.1 (3.4 only if a gem we need fails on 4.0), Postgres, Redis Streams,
Hotwire, Tailwind, Solid Queue, Pundit, RSpec, Docker Compose, Kamal.

- `web/`: Rails app, runs as web, consumer and worker
- `gateway/`: plain Ruby (no Rails), holds the charger WebSockets
- `simulator/`: fake chargers
- `docs/`: design, decisions, tracking
## 4. Commands

Ruby is not on the Windows host; commands run in Docker. App: http://localhost:3100, gateway: port 9000.
For speed, code is not reloaded: after a change run `docker compose restart web worker consumer`,
or start with `RELOAD_CODE=1` (slow). Logs: `docker compose logs web`.

| Purpose | Command | State |
| --- | --- | --- |
| Simulated charger (Git Bash) | `bash simulator/run.sh`; one charge: `visit.sh`; all 20: `fleet.sh` | works |
| Setup and run | `docker compose up` | works |
| Prepare database | `docker compose run --rm web bin/rails db:prepare` | works |
| Test | `docker compose run --rm web bundle exec rspec` (also `gateway` for `web`) | works |
| Lint | `docker compose run --rm web bin/rubocop` | works |
| Security | `docker compose run --rm web bin/brakeman` | works |
| Dependency audit | `docker compose run --rm web bundle exec bundler-audit check --update` | works |

## 5. Architecture rules (never break)

- The gateway makes no decisions and never touches Postgres.
- The gateway and Rails talk only through Redis.
- Only one consumer runs, handling one message at a time, in order.
- The consumer saves, replies, then marks the message as done.
- Every OCPP handler gives the same result if a message arrives twice.
- Disconnect events from old connections are ignored.
- Commands expire after 30 seconds, and the gateway drops expired ones.
- Energy in Wh, power in W, money in paise, always whole numbers.
- The price is copied to the session when it starts.
- An AI reset never runs without a person approving it in the console.
- Passwords and tokens are stored only as hashes.

Also settled: the charging table is `charging_sessions` (`sessions` belongs to Rails login).
Reply keys are `ocpp:reply:<charger>:<connection>:<msgId>`. `pending_actions` can be `declined`.
A missing stop is billed at the last reading with `review_reason` set. No GST for now.
The Ask bar and the MCP server use the same tool classes.

## 6. Code rules

- Controllers stay short: read the request, check permission, call one service, respond.
- One service does one job, such as `Billing::CreateBill`.
- Models hold data rules and table links only.
- Screens are built from shared ViewComponents, with no database queries inside them.
- Small Stimulus controllers; Turbo does the rest.
- Every action goes through a Pundit policy, and a test fails if one is missing.
- Important rules live in Postgres and in Rails; `strong_migrations` blocks risky changes.
- Strict loading is on, so a page with too many queries fails in tests.
- RuboCop decides style. One small branch per task, a pull request, merge only when checks pass.
- Log errors with the charger and session ID. Never ignore them silently.

A feature is done when: it works on a phone, in dark and light themes; has loading, empty and
error screens; its role check is tested and its changes are in the audit log; all checks are
green and it is live on the server.

## 7. UI rules

- Futuristic, fast, alive. Burgundy and white (default), plus a burgundy-tinted dark theme.
- Burgundy for main actions, energy, menu and headings. Faults are orange-red.
- Glass panels, soft glow, grid and motion, with text kept readable. The assistant is "Morbis".
- Energy flows on screen only when power is really flowing.
- One main button per screen; any charger is at most two clicks from home.
- Plain words ("Plugged in, not charging yet", not "Preparing").
- Every click responds at once, even while the charger is still answering.
- Status is always colour, icon and word together.
- Empty screens help and offer a button, never a blank table.
- Works on a phone: an operator at a charger can do everything.
- Full keyboard use, good contrast, reduced motion on request.

## 8. Testing

- RSpec. Services and handlers fully tested; one browser test per main journey.
- Every OCPP handler is tested with recorded messages, **each sent twice**.
- Billing, alert rules and stuck-session detection.
- Every MCP tool: role checks, approval, decline and expiry.
- The scenarios in the PRD's "Testing and demo plan".
- From phase 4: 20 AI questions with known answers, run before every release.

## 9. How to work

- One phase at a time, in BUILD_PLAN order.
- Before each task, explain it in full (what, how, where stored, logic, tools) in `docs/plans/`
  and in chat. **Write no code until I confirm.** Then use a small branch.
- At the end of a phase, run its "Done when" test, show me the result, and wait for my OK.
- Never say tests pass unless you ran them. Show the output.
- Tick off finished tasks in BUILD_PLAN.md.
- I know Node.js, NestJS and Prisma but am new to Rails. The first time you use a Rails idea,
  explain it in one or two lines and compare it with the Node version.

## 10. Tracking

**Session start:** read this file, then STATUS.md, then the task file it points to. Read older
task files only when the work touches them. Check `git status`, recent commits and tests. If
notes and code disagree, trust the code, fix the notes and tell me. Then tell me in 3 lines:
where we are, what is next, and any problem.

**During a task:** copy [the template](docs/tracking/TEMPLATE.md) to
`docs/tracking/tasks/P<phase>-<nn>-<name>.md` (e.g. `P2-03-gateway-login.md`). Write Goal and
Plan before code. Update the file after each important step: a session can stop without warning.

**Task end:** complete the task file, update STATUS.md, and commit both together with the code.
If you stop halfway, write the exact next step.

Short facts, not a story. Never claim something works unless you ran it. Never store passwords,
tokens or keys. STATUS.md stays one page.

**Decisions:** one file per new big technical choice, `docs/decisions/0001-<name>.md`, from
[the template](docs/decisions/TEMPLATE.md). Don't copy decisions already in SYSTEM_DESIGN.md.

## 11. Ask me before you

- add a gem that isn't in the docs
- change the database design
- delete data
- push or deploy (once CI deploys `main`, a merge is a deploy)
- change a rule in section 5

## 12. Never

- Commit secrets.
- Skip or delete a failing test to make checks pass.
- Edit a migration that has already been deployed.
