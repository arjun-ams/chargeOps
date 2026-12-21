# P0-01: Run an OCPP simulator and read the raw messages

## 1. Goal
See real OCPP 1.6J messages on the wire and save them as samples for later handler tests.
Source: BUILD_PLAN "Phase 0"; SYSTEM_DESIGN "Charger events" and "Open points".

## 2. Plan
1. Compare open-source simulators: OCPP 1.6J and HTTP Basic auth are required.
2. Arjun picks one (BUILD_PLAN "Still to decide").
3. Run it in Docker against a throwaway logging server.
4. Capture boot, heartbeat, status, authorize, start, meter values and stop.
5. Save the raw messages and explain them.

## 3. Done
- `simulator/log_server.rb`: throwaway server, standard library only. Not the gateway.
- `simulator/capture.sh`: plays one visit of charger KR-12.
- `simulator/samples/one-visit.jsonl`: handshake and every frame both ways.

## 4. Decisions
shiv3 simulator, picked by Arjun. See `docs/decisions/0001-use-shiv3-simulator.md`.

## 5. Checks
- `bash simulator/capture.sh` (Git Bash): ran twice. Last run: Basic auth accepted, 15 calls from
  the charger (7 StatusNotification, 2 Authorize, one each of Boot, SecurityEvent, Heartbeat,
  Start, MeterValues, Stop).
- No automated tests exist yet.

## 6. Problems and traps (for Phase 2)
- **Password:** with `--authorization-key` the charger sends the key's decoded bytes, not the hex
  text. The gateway and Rails must hash and compare the right form. Not yet decided.
- **SecurityEventNotification** arrives after boot and is not in the design. The consumer needs an
  answer for actions it does not handle.
- **StatusNotification for connector 0** (whole charger) arrives at boot.
- **Authorize** arrived twice: our command, then the simulator's own check before the start.
- MeterValues `value` is a string, with a unit. StopTransaction had no `reason`.
- The charger offers `permessage-deflate` compression; the log server did not accept it.
- Git Bash needs `MSYS_NO_PATHCONV=1` for Docker volume paths (set in the script).

## 7. Left to do
Nothing for this task. Not captured: commands sent to the charger (needed for Phase 3).
