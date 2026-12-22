# P4-07 plan: daily AI limit

Status: **waiting for Arjun's OK. No code yet.**

## Goal
Morbis cannot be used without end: a daily cap, and a clear message when it is reached or the AI
is unavailable.

## What you will see
- Under the chat box: **"28 of 30 questions left today"**.
- At the limit: "You have used today's questions. They come back at midnight." Nothing is sent to
  Google.
- If the whole team reaches its cap: "Morbis has reached today's limit."

## The limits
| Limit | Default | Why |
| --- | --- | --- |
| Each person | 30 a day | One person cannot use it all |
| Everyone together | 100 a day | Protects the free limit, or your bill |

We are on the free tier, so this counts **questions**, not money. Both numbers can be changed in
`.env` (`MORBIS_USER_LIMIT`, `MORBIS_DAILY_LIMIT`).

## Logic
1. Typed questions, **Try again** and **Explain this** all go through `Morbis::Start`, so the check
   sits there.
2. It adds 1 to today's count. Over either cap, the question is refused and nothing is queued.
3. A question that fails still counts: it used your Google allowance.
4. The count starts again at midnight, India time.

## Not counted
The morning briefing (one a day) and outside apps through MCP, which use their own AI.

## Where it is stored
In Redis, as two counters that expire on their own. **No database change, no new gem.**

## Rails idea
Redis `INCR` with an expiry, as in a NestJS rate-limit guard.

## "AI unavailable"
Busy, out of quota, bad key and timeout already show a plain message with **Try again**. No new
work there.

## Checks
Tests: both caps, a new day, Explain this counted, nothing queued when refused. Then a look at the
chat on your running app. No Gemini request is needed.

## Not in this task
Counting tokens or rupees, a settings screen, the 20 test questions.
