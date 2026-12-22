# P3-01: notifications and the bell

## 1. Goal
Problems show in the app, with an unread count. Plan: `docs/plans/P3-01-notifications.md`.

## 2. Done
- `alerts` table, `users.alerts_seen_at`; `Alerts::Open/Resolve/Check/Acknowledge/Inbox`.
- Bell on every page, Notifications on Home (replaces "Needs you") and at `/alerts`.
- `bash simulator/fault.sh` (`clear` to undo).

## 3. Decisions
- No Slack or email for now (Arjun).
- A silent charger is reported as soon as it is marked offline; a closed connection after 60 s.
- `notified_at` is unused until Slack or email exist.
- The role test skips `alert_reads#create`: anyone may mark their own as read. Own test added.

## 4. Checks
- RSpec 175, RuboCop, Brakeman clean.
- Built-in browser: fault and 19 offline messages arrived without reload; opening the bell gave 0;
  Acknowledge and Resolved shown; phone width and dark theme.
- Stuck charge and app-delay messages: tests only.

## 5. Problems
Stopping the fleet makes one message per charger (19).

## 6. Left to do
Next: remote commands.
