# P4-04 plan: the Ask bar (Morbis)

Status: **confirmed by Arjun and built.** Model changed to `gemini-4-hydrogen` at Arjun's request.

## Goal
Type a question inside ChargeOps and Morbis answers from your live data, using the seven tools.
Layout from `docs/design/ask.html`.

## What you will see
- An **Ask Morbis** bar on Home, with example questions typing themselves. **Ctrl K** opens it
  from any page.
- A chat page: your question, then the answer appearing bit by bit.
- While it works, what it is doing: "Looking at KR-12's faults…".
- A small **card** under the answer with the figures (a table of chargers, faults or sessions),
  and a **source** link to the page they came from.
- A reset request shows the **approval card** right there.
- If Gemini is down or the free limit is reached, a plain message and a **Try again** button.

## How one question works
1. You send it. The page answers at once and shows your question.
2. A background job sends it to Gemini with the list of tools your role may use.
3. Gemini asks for a tool. Our code checks your role, reads the data and writes the audit log.
4. Gemini words the answer, and it streams to your screen.

## Where it is stored
**No database change.** The chat is kept in Redis for 1 hour, so "restart it" knows what "it"
is, then it is gone. **New chat** clears it sooner.

## To build
| Part | Job |
| --- | --- |
| `/ask` page and Home bar | Type and read |
| `AskJob` | Talks to Gemini off the web request |
| `Morbis::Chat` | The instructions, the tools and the history |
| Adapter | Turns the seven tools into RubyLLM tools, as for MCP |
| Components | Messages and result cards |

**One new gem:** `ruby_llm`, already named in your build plan. `compose.yml` passes
`GEMINI_API_KEY` from `.env` to the app.

## What leaves your computer
Your question, the recent chat and the tool results go to Google. On the free tier Google may use
them to improve its products. The data is simulated and the tools send no names, emails or phone
numbers. **Do not type private things.**

## Rails idea
The job streams to the browser with Turbo Streams, like pushing socket events from a BullMQ worker.

## Checks
Tests use a pretend Gemini, so they are free and repeatable: roles, audit, reset asks for
approval, errors, history expiry. Then a few real questions with your key, and a check that
`gemini-3.8-flash` works with the tools.

## Not in this task
"Explain this" on alerts, the morning briefing, the daily limit, charts in answers, saved chat
history, and the 20 fixed test questions (needed before a release).
