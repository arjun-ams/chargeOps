# P3-02: remote commands

## 1. Goal
Start, stop, restart and unlock from the charger page. Plan:
`docs/plans/P3-02-remote-commands.md`.

## 2. Done
- `commands` table; `Commands::Send/Answer/Expire`, `ExpireCommandsJob`, `CommandPolicy`.
- Consumer reads `ocpp:results` too; `gateway/lib/gateway/commands.rb` sends.
- Fleet answers commands. WF-06 stays silent (`SILENT` in compose.yml) to show Timed out.

## 3. Decisions
- Buttons have their own stream, so a Viewer is never sent them.
- An open confirm box is not redrawn by a live update. It goes away if its action stops being possible.
- The gateway only reads commands queued after it started.

## 4. Checks
- RSpec 189, gateway 10, RuboCop, Brakeman clean. `simulator/repeat.sh` still passes.
- Built-in browser: KR-12 unlock, restart, start, stop Accepted; KR-13 start and stop; WF-06
  Timed out. Not checked: dark theme for the new card, a real phone.

## 5. Problems
A `cat >` with no input in a script hung it; give long commands `</dev/null`.

## 6. Left to do
Next: live session page and bills.
