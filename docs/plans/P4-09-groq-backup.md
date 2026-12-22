# P4-09 plan: Groq as the backup AI (free plan)

Status: **waiting for Arjun's OK. No code yet.**

## Goal
When Gemini is busy or out of free requests, Morbis still answers. Free plans only, no billing.

## Order
1. Gemini `gemini-4-hydrogen`
2. Gemini `gemini-3.6-flash`
3. **Groq `openai/gpt-oss-120b`** (supports tools)

## Logic
- If Gemini fails (limit, busy, error or timeout), the same question is asked on Groq, with the
  same tools, role checks, approvals and audit log.
- After Gemini fails, go **straight to Groq for 10 minutes**, so no one waits and no Gemini
  requests are wasted.
- At most 3 tool rounds per question instead of 5, to save requests.
- The morning briefing uses the same backup.
- A restart still only makes a request, and never two for the same charger.

This replaces the "5 calls a minute" pacing idea: Morbis moves on instead of waiting.

## Free limits
| | Requests | Note |
| --- | --- | --- |
| Gemini | 20 a day | Seen on Arjun's Rate Limit page |
| Groq | about 10 a minute, 100 a day, 8,000 tokens a minute | From Groq's docs; it is not clear these are the free plan's |

The token limit is the tight one: a question using several tools could reach it. Check the real
numbers at `console.groq.com/settings/limits`.

## Where it is stored
`GROQ_API_KEY` stays in `.env`; `compose.yml` passes it to the app. **No database change, no new
gem**: `ruby_llm` talks to Groq through its OpenAI-style address.

## What leaves your computer
Questions and tool results now also go to **Groq** (a US company). The data is made up, with no
names, emails or phone numbers. Its docs say requests are not kept by default.

## Checks
Tests with a pretend AI: Gemini fails and Groq answers, the 10 minute skip, both fail, the
briefing. Then one or two real questions on Groq, including a tool call.

## Not in this task
Choosing the model on screen, billing.
