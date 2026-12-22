# P4-03: approval cards

## 1. Goal
A person approves every AI reset. Plan: `docs/plans/P4-03-approval-cards.md`.

## 2. Done
- `Actions::Approve/Decline/Expire`, `ExpireActionsJob`, policy and two controllers.
- Cards with a countdown on Home and Notifications (admin and operator only).
- Commands from an approval have source `ai`, shown as "(AI)".

## 3. Decisions
- `approved_by_id` is only for approvals; who declined is in the audit log.
- If the charger is offline at approval, the request goes back to waiting.
- A card shows only while it waits; once answered or expired it is removed (Arjun's request).

## 4. Checks
- RSpec 260, RuboCop, Brakeman clean.
- Asked for a restart through `/mcp`; the card appeared on an open Home page, Approve
  restarted KR-12 (Accepted). Test token revoked. Decline and expiry: tests only.

## 5. Problems
None.

## 6. Left to do
Next: the Ask bar with Gemini.
