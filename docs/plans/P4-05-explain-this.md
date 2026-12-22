# P4-05 plan: "Explain this" on alerts

Status: **waiting for Arjun's OK. No code yet.**

## Goal
One click on an alert, and Morbis says what happened, the likely cause and what to try.

## What you will see
- An **Explain this** button on each alert, on **Home** and **Notifications**.
- It opens a **new** Ask chat with the question already sent, for example:
  "Explain the alert: KR-12 has a fault (plug 1, GroundFailure), opened 22 Dec, 06:42."
- The answer has three short parts: **What happened**, **Likely cause**, **What to try**.
- Then you can ask a follow-up, or say "restart it" and get the approval card.

## Logic
1. The button sends only the alert's number.
2. The server writes the question from the alert itself, adding the charger, plug, error code,
   session and time.
3. It goes through the same job as a typed question. Morbis reads the facts with the tools you
   already have (charger status, fault history, session details).
4. A button press never restarts anything. A restart still needs your approval.

## One rule to relax
Morbis now answers **only** from our data. Our data says *what* happened, not *why*. For an
explanation it may also use general charger knowledge, and must label it as a **common cause, not
confirmed**.

## Who can use it
Admin, Operator and Viewer. A Viewer gets the explanation but cannot ask for a restart.

## Where it is stored
**No database change and no new gem.** The answer stays in the chat for 1 hour.

## To build
| Part | Job |
| --- | --- |
| `Alerts::Question` | Turns an alert into the question |
| A route and short controller | Send it to Morbis |
| `AlertListComponent` | The button |
| Morbis instructions | The three parts and the "common cause" label |

## Limits
- The "App delay" alert gets no button: no tool can look at it.
- Each click uses your free Gemini limit, and Gemini can be busy. **Try again** works as now.
- It is not in the small bell panel.

## Checks
Tests with the pretend Gemini: the right question for each kind of alert, viewer allowed, a second
click while waiting, visitors refused. Then one real click on your running app.

## Not in this task
Morning briefing, daily limit, the 20 test questions.
