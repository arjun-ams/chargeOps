# P0-04: web/, gateway/ and simulator/ started by one `docker compose up`

## 1. Goal
The empty application, running locally with every process.
Source: BUILD_PLAN "Phase 0"; SYSTEM_DESIGN "Code layout and deployment".

## 2. Plan
1. Generate the Rails 8.1 app in `web/` on Ruby 4.0, in Docker. Only Rails defaults plus
   gems named in the docs. RSpec instead of Minitest.
2. Solid Queue tables in the one Postgres database. Theme moved into the app.
3. `gateway/`: tiny test gateway (holds the WebSocket, no OCPP logic).
4. `compose.yml`: postgres, redis, web, css, consumer (placeholder), worker, gateway, simulator.
5. Start it, check each part, run tests, RuboCop, Brakeman, bundler-audit.

## 3. Done
- `web/`: Rails 8.1.4 on Ruby 4.0, RSpec, Solid Queue, ChargeOps theme, one home page.
- `gateway/`: test gateway on Falcon. Holds the WebSocket and logs; never replies.
- `compose.yml`: postgres 18, redis 8, web, css, consumer (placeholder), worker, gateway, simulator.

## 4. Decisions
- One database: Solid Queue tables are a normal migration.
- Web on port 3100 (another project on this computer uses 3000).
- Removed `image_processing` from the Rails default gems (not in the docs).
- CSS scans `app/` only; scanning `log/` caused endless rebuilds.

## 5. Checks
- Clean copy of the staged files, no image, new volumes: `docker compose up` started all 8 services.
- Home page loads in a browser with the theme; no console errors. Simulator connects to the gateway.
- Worker registered supervisor, dispatcher and worker.
- RSpec 2 examples, 0 failures. RuboCop no offenses. Brakeman 0 warnings.
  bundler-audit no vulnerabilities.
- Not checked: production Dockerfile, CI, Linux host.

## 6. Problems
- The simulator's BootNotification times out after 30 s: expected, the test gateway does not reply.

## 7. Left to do
Nothing.
