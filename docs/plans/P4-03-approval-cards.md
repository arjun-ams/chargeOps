# P4-03 plan: approval cards

Status: **waiting for Arjun's OK. No code yet.**

## Goal
A reset that the AI asks for reaches the charger only after a person clicks **Approve**.

## What you will see
A card at the top of **Home**, and on the **Notifications** page:

> **Waiting for your approval**: Soft restart of KR-12
> Asked by Ravi's AI · Reason: stuck in Faulted · Expires in 4:12
> [Approve restart] [Decline]

- It appears without a refresh, with a countdown.
- After you answer, or time runs out, it says what happened.
- The charger page's command table marks that command as from AI.

## Who can do what
Admin and Operator see the cards and answer them, including their own requests. Viewers see none.

## Logic
1. `reset_charger` saves the request (already built) and now also pushes the card to the screen.
2. **Approve**: the request is locked, so only one person's answer counts. It is sent with the
   same code as the **Restart charger** button, so Sending, Accepted and Timed out work as usual.
3. If the charger is offline at that moment, nothing is sent and the card stays with a message.
4. **Decline**: saved. Nothing is sent.
5. **5 minutes pass**: a background job marks it expired. Approving late is refused.
6. `action_status` then tells the AI which of these happened and what the charger answered.

Every approve, decline and expiry goes in the audit log.

## Where it is stored
**No database change.** It uses `pending_actions` and `commands`.

## To build
| Part | Job |
| --- | --- |
| `Actions::Approve`, `Decline`, `Expire` | The three endings |
| Policy and controller | Who may answer |
| `ApprovalCardsComponent` | The cards |
| `countdown_controller.js` | The timer on screen |
| Expiry job | Runs when the 5 minutes end |

No new gems.

## Rails idea
`ActiveJob` with `wait_until` is a delayed job, like a BullMQ job with a `delay`.

## Checks
Tests: approve, decline, expiry, two clicks, offline charger, viewer refused, nothing sent without
approval. On the running app: ask for a reset through `/mcp`, approve it, watch KR-12 restart.

## Not in this task
The Ask bar, and approval by email or Slack.
