# ChargeOps build plan

Dec 21, 2026 · @Arjun

ChargeOps is built in 11 phases. The first six end with a live, polished product; the other five add the advanced features one at a time. What to build is in the [PRD](https://claude.ai/artifact/UyXk2rNftPMF6fV1kFjeMv), how it works is in the [system design](https://claude.ai/artifact/MzdzDvkH6QP1RhxRVP1bZi), and the tables are in the [database design](https://claude.ai/artifact/WQ8Ty7VKQKm2Mrx2TPv6R8).

## The plan at a glance

*Diagram: Six phases in order to go live, then five in any order (Build plan · 11 phases)*

- **Phases 0 to 5 go in order.** Each one uses what the one before it built.
- **Every phase ends with something you can open and use.** Nothing is left half-connected, so you can stop after any phase and still have a working app.
- **First good moment to show someone: the end of phase 3.** By then chargers connect, cars charge and bills appear, all live.
- **Design comes first**, and the AI also lives inside the app. The “If time runs short” section says what to cut.

## Look and feel

The app should feel futuristic, fast and alive. The feeling of the future comes from three things: it already knows what matters, you can talk to it, and everything moves in real time.

*Diagram: Home: ask anything, see what needs you, watch the network live (Home screen sketch · sample numbers, layout only)*

This sketch shows the layout only. Phase 0 turns it into finished designs.

### Style

- **Burgundy and white.** White is the default theme, with a burgundy-tinted dark theme. Burgundy also colours the side menu, headings and card edges. Faults are orange-red, so they stand out from it.
- Large, quiet numbers and plenty of space.
- Soft, quick motion. Energy visibly flows on a charger only when power is really flowing.
- Futuristic touches: a soft burgundy wash and grid, glass panels, glow and a live network map. Text must stay easy to read, and reduced motion turns movement off.
- The assistant is called **Morbis**.
- The approved screens are in [design mockups](design/index.html).

### Rules for being easy to use

| Rule | In practice |
| --- | --- |
| One clear next step | Each screen has one main button. Any charger is at most two clicks from home |
| Plain words | “Plugged in, not charging yet” instead of “Preparing” |
| Never a frozen screen | Every click shows a response at once, even while the charger is still answering |
| Status is never only a colour | Always colour, icon and word together, so colour-blind users can read it |
| Helpful empty screens | “No chargers yet. Add your first one” with a button, never a blank table |
| Works on a phone | An operator standing at a charger can do everything |
| Comfortable for everyone | Full keyboard use, good contrast, and less motion for people who ask for it |

## Features that feel like the future

| Feature | What the user experiences | Phase |
| --- | --- | --- |
| Living network | Every charger is a tile that changes the moment the real one does | 2 |
| Live charging | The graph draws itself, and energy and cost count up as you watch | 3 |
| Ask bar | Press Ctrl K and type in your own words. The answer streams in with live cards and charts, not only text | 4 |
| Morning briefing | Home opens with what happened overnight and what to do first | 4 |
| Explain this | One button on every alert: what happened, the likely cause, what to try | 4 |
| One-tap approval | The AI suggests a fix. You approve or decline it, with a 5-minute countdown | 4 |
| Scan and charge | A driver scans a QR code and a charging ring fills up on their phone, with no app to install | 6 |
| Night replay | Drag a slider to replay last night across the whole network | 8 |

### How the AI stays trustworthy

The assistant works through MCP and through the Ask bar inside the app, so nobody needs a separate tool.

- **One set of tools, two doors.** The Ask bar and the MCP server use the same seven tools, with the same role checks, approvals and audit log.
- **Answers show their source.** Each one links to the charger, session or alert it came from.
- **It never acts alone.** A reset always waits for a person.
- **The app works without it.** If the AI service is down, only the AI parts say so.

## Phase 0: Design and setup

The deploy tasks wait until there is a server and domain (decided by Arjun, Dec 2026). Work goes on locally.

**Goal:** you know exactly what you are building, and an empty app is already online.

- [x] Run an OCPP simulator and read the raw messages
- [x] Design six screens: home, charger, live session, alerts, Ask bar, and home on a phone
- [x] Save the colours, text sizes and spacing as a Tailwind theme
- [x] Create the repository with `web/`, `gateway/` and `simulator/`, started by one `docker compose up`
- [x] Set up GitHub Actions: RuboCop, RSpec, Brakeman and bundler-audit
- [ ] Deploy the empty Rails app and a tiny test gateway with Kamal
- [ ] Keep one WebSocket open through Kamal’s proxy for 10 minutes

**Done when:** `app.<domain>` opens over HTTPS, and a push to the main branch deploys by itself.

**New to you:** Rails folders and commands, RSpec (like Jest), Kamal.

Going online before building anything feels early, but it finds server problems while the app is still tiny.

## Phase 1: Foundation

**Goal:** staff can log in and set up the whole network by hand.

- [x] Login with the Rails 8 generator, and three roles with Pundit
- [x] App frame: side menu, dark and light themes, pop-up messages, loading and empty screens
- [x] Shared building blocks with ViewComponent: button, card, table, status badge, form field, dialog
- [x] Tables for users, sites, tariffs, chargers, connectors, customers, id\_tags and audit\_logs
- [x] Pages for sites, chargers, connectors and prices; adding a charger shows its password once
- [x] Pages for customers and their cards
- [x] Audit log: every change is recorded and can be viewed
- [x] Sample data: 3 sites, 20 chargers, 10 customers

**Done when:** an admin can add a site with a charger in under a minute, and a Viewer can’t change anything.

**New to you:** Active Record (like Prisma), migrations, and Turbo, which updates parts of a page without React.

## Phase 2: Chargers come alive

**Goal:** simulated chargers connect, and the screen reacts the moment they do.

- [x] Simulator script: one charger first, then 20
- [x] Gateway: connection, password login, connection ID, passing messages
- [x] Redis streams, reply keys and the consumer
- [x] Seven event handlers, built in the order of a real visit: boot, heartbeat, status, authorize, start, meter values, stop
- [x] Tables for charger\_events, charging\_sessions, meter\_values and failed\_messages
- [x] Offline check, with its guard for when Rails itself is behind
- [x] Living network on the home screen, and a live charger page
- [x] Tests from recorded messages, each sent twice

**Done when:** stopping one simulator turns its tile offline without a refresh, and a repeated StartTransaction still gives one session.

**New to you:** async Ruby (like Node’s event loop) and Turbo Streams for live updates.

This is the hardest phase. Get one charger working from end to end before starting the other 19.

## Phase 3: Control and billing

**Goal:** the app can run a charging business from start to bill.

- [x] Remote start, stop, reset and unlock, with live status and the 30-second expiry
- [x] Live session page: graph, energy and cost counting up
- [x] Bills: price copied at the start, whole numbers, one per session
- [x] Session list, and each customer’s history
- [x] Alerts for offline, fault and stuck, shown in the app (bell and Notifications), with an acknowledge button
- [x] A review list for sessions that never got a stop

**Done when:** a visit goes from card tap to a ₹245 bill without one page refresh, and Reset moves from Sending to Accepted on screen.

**New to you:** Solid Queue for background jobs (like BullMQ).

This is the first version worth showing to someone.

## Phase 4: The AI layer

**Goal:** you can talk to the network, and it tells you what matters.

- [x] Seven tools as plain Ruby classes, each checking the user’s role
- [ ] MCP server with personal tokens, tested with MCP Inspector and then Claude Code
- [x] Approval cards with Approve, Decline and a countdown
- [x] Ask bar with streaming answers and live cards, using the [RubyLLM](https://github.com/crmne/ruby_llm) gem
- [x] “Explain this” on every alert
- [x] Morning briefing at 08:00 on the home screen (Slack later)
- [x] A daily spending limit, and a clear message when the AI is unavailable
- [ ] 20 test questions with known answers, run before every release

**Done when:** “Why did KR-12 fail last night?” gets the right answer with links, both in the app and in Claude. A Viewer who asks for a reset is politely refused.

**New to you:** tool calling and MCP.

The 20 test questions matter most. An assistant that looks clever but gives wrong numbers is worse than none.

## Phase 5: Polish and launch

**Goal:** a stranger can open it and be impressed without your help.

- [ ] Finish every loading, empty and error screen
- [ ] Smooth the motion, and check the phone layout on a real phone
- [ ] Check keyboard use, contrast and reduced motion
- [ ] Run all 20 chargers together with no lost sessions
- [ ] Chaos script that causes faults, disconnects and stuck sessions for demos
- [ ] Read-only demo login, with a limit on how many AI questions a visitor can ask
- [ ] README with diagrams, decisions and setup steps
- [ ] Demo video of 2 to 3 minutes

**Done when:** someone who has never seen it understands the home screen in 30 seconds, and every test scenario in the PRD passes.

## After launch

These five phases cover every advanced feature in the PRD. Each one can be released on its own. Phase 6 comes first because anyone can understand it in a demo.

### Phase 6: Scan, pay, charge

- [ ] A QR code for each connector that opens a phone page
- [ ] Test payment with Razorpay, and a refund for unused money
- [ ] The charger gets its own energy limit, and the app watches the readings as well
- [ ] A charging ring that fills up live on the phone
- [ ] PDF invoice
- [ ] Customer page with past sessions and invoices

**Done when:** a driver goes from scan to charging in under 30 seconds, and a ₹200 charge stops at its limit even with Rails switched off.

### Phase 7: Smart energy

- [ ] Keep each site under its power limit by sharing power between chargers (SetChargingProfile)
- [ ] Rebalance when a car starts or finishes
- [ ] Peak and off-peak prices
- [ ] Idle fee when a car stays plugged in after charging
- [ ] A site page that shows power flowing to each charger

**Done when:** five cars charge at one site and the total never goes above its limit.

### Phase 8: Map, reports, replay

- [ ] Map of all sites with live status
- [ ] Uptime per charger and revenue per site, with CSV download
- [ ] Night replay: drag a slider through last night’s events

**Done when:** you can replay last night and see the moment KR-12 failed.

### Phase 9: Open platform

- [ ] Public API with keys, limits and documentation
- [ ] Signed webhooks for events such as `session.completed`, with retries
- [ ] Searchable log of every OCPP message
- [ ] Remote charger settings, diagnostics and firmware tracking

**Done when:** another app can receive a finished session within seconds, without your help.

### Phase 10: Run it like a real product

- [ ] Error tracking with Sentry
- [ ] An uptime check that runs outside the server
- [ ] Daily database backup, and one practice restore
- [ ] A staging copy for trying changes first

**Done when:** you have deleted the staging database on purpose and restored it from a backup.

## How we write the code

### Versions

Start on **Ruby 4.0 and Rails 8.1**. [Rails 8.1](https://github.com/rails/rails/releases) is the newest stable version. If a gem doesn’t work on Ruby 4.0 yet, use 3.4.

### Rules

| Area | Rule |
| --- | --- |
| Controllers | Short: read the request, check permission, call one service, respond |
| Services | One class does one job, such as `Billing::CreateBill` |
| Models | Data rules and links between tables only |
| Screens | Built from shared ViewComponents; no database queries inside them |
| JavaScript | Small Stimulus controllers; Turbo does the rest |
| Permissions | Every action goes through a Pundit policy, and a test fails if one is missing |
| Database | Important rules live in Postgres as well as in Rails; `strong_migrations` blocks risky changes |
| Speed | Strict loading is on, so a page that runs too many queries fails in tests |
| Tests | Services and handlers fully tested, plus one browser test for each main journey |
| Style | RuboCop decides, so nobody argues about formatting |
| Git | One small branch per task, a pull request, and merge only when checks are green |
| Decisions | A short note in `docs/decisions/` for every big choice |
| Errors | Logged with the charger and session ID, never silently ignored |

### A feature is done when

- It works on a phone, and in dark and light themes
- It has loading, empty and error screens
- Its role check is tested, and its changes appear in the audit log
- All checks are green and it is live on the server

## If time runs short

To launch sooner, cut these four, in this order:

| Cut | What you lose |
| --- | --- |
| Slack and email alerts | Alerts appear only inside the app |
| Half of the design work | Three designed screens instead of six |
| Extra motion and polish | It works well but feels plainer |
| Ask bar and “Explain this” (the biggest saving) | The AI works only through Claude, not inside the app |

**Never cut:** role checks, AI approvals, safe handling of repeated messages, and billing tests. These are what separate a real system from a pretty demo.

### The biggest risk

The beautiful parts are more fun than the gateway, so it is tempting to polish screens first. Build each feature plain and working, then polish it in phase 5.

## Before starting

This plan assumes three answers. Change them here if you disagree:

- A session with a missing stop is billed at its last reading and marked for review.
- Bills have no GST for now.
- Operators get a Decline button for AI requests.

Still to decide:

- [ ] Domain name and VPS provider (needed for phase 0)
- [x] Which OCPP simulator to use: [shiv3/ocpp-cp-simulator](https://github.com/shiv3/ocpp-cp-simulator)
- [ ] Slack or email for alerts (later; in the app only for now)
- [ ] LLM provider and monthly spending limit (needed for phase 4)
