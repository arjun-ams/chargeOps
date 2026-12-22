# P2-07 plan: living network and live charger page

Status: **confirmed by Arjun and built.** See the task file.

## Goal
Home and the charger page change by themselves when a charger does. This meets the phase's "Done
when": stopping a simulator turns its tile offline without a refresh.

## What you will see
Following `docs/design/home.html` and `charger.html`.

**Home**
- The energy network map: a core, a hub per site and a node per charger.
- "Needs you": chargers with a fault or offline, each with an open button.
- Three numbers: charging now (kW and cars), energy today, chargers online.
- A tile for every charger, grouped by site.

**Charger page:** status and last message, each plug with its current energy and power, machine
details, "What happened" (the diary) and recent sessions.

Energy flows on screen **only** when a plug is charging and a reading in the last 30 seconds shows
power above zero.

## How it updates
1. The consumer saves a message and sends the reply.
2. If something visible changed, Rails renders the live part of the screen.
3. They go through Redis to Action Cable, and on to open browsers.
4. Turbo swaps them in, changing only what differs, so animations do not restart.

The offline check does the same. If sending fails, it is logged and the message still counts as
done: the screen never delays a charger.

If the browser loses the connection, a "Live updates paused" note appears, and the page reloads its
data when the connection returns.

A **Turbo Stream** is the server pushing HTML over a WebSocket, like Socket.IO in Node, except the
browser needs no code to draw it. Only signed-in users can connect.

## Where things are stored
Nothing new. It reads the existing tables. Redis carries the updates.

## Code

| File in `web/` | Job |
| --- | --- |
| `app/services/network/snapshot.rb` | Loads everything a screen shows, in a few queries |
| `app/services/network/broadcast.rb` | Sends the changed pieces |
| `app/components/network_map_component` | The SVG map |
| `app/components/charger_tile_component` and others | Tiles, numbers, plugs, diary, sessions |
| `app/views/pages/home.html.erb`, `chargers/show.html.erb` | The two screens |
| `app/javascript/controllers/live_controller.js` | The "paused" note and reload |
| `config/cable.yml` | Development uses Redis, so the consumer can reach browsers |

## Tools
Turbo Streams, Action Cable, Redis, ViewComponent, Tailwind, inline SVG, one small Stimulus
controller. No new gems.

## Tests
- Each piece shows the right words, colour and icon; flow only when power is flowing.
- A status change sends an update; a heartbeat with no change sends none.
- Pages load without querying record by record.
- By hand in the browser: run a visit and watch, stop the simulator, check phone width, dark theme
  and reduced motion.

## Not in this task
- Ask bar (Phase 4); revenue, bills, remote-command buttons and the live graph (Phase 3).
- Automated browser tests. They need the `capybara` gem and a headless browser, which are not in
  the docs. I will propose them with task 8.
