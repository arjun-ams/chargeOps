# P2-07: living network and live charger page

## 1. Goal
Home and the charger page change by themselves. Plan (confirmed):
`docs/plans/P2-07-live-screens.md`.

## 2. Done
- `Network::Snapshot`, `ChargerDetails`, `LivePower`, `Broadcast`.
- Components: home network, map, tile, needs-you, charger live part.
- `live_controller.js`; development cable now uses Redis.

## 3. Decisions
- The whole live block is sent and morphed, not single pieces: simpler, and only differences change.
- A charger shows its busiest or faulted plug (`Charger#display_status`).
- Power counts only from a Charging plug with a reading in the last 30 s.
- The minute job redraws everything, so stale power and "last seen" clear.
- The map sizes itself to its contents (local data has 7 sites).
- Plugs are rows, not a table, so they fit a phone.

## 4. Checks
- RSpec 153, RuboCop and Brakeman clean.
- Built-in browser: a charge showed 50 kW flowing without reload; stopping the simulator turned
  the KR-12 tile offline without reload; "paused" note shown and cleared; phone width, dark theme.
- Not checked: reduced motion (global CSS rule only), a real phone, keyboard use of the map.

## 5. Problems
The consumer and worker do not reload code: restart them after changing a component.

## 6. Left to do
Nothing. Next is task 8: recorded tests, browser tests, 20 chargers.
