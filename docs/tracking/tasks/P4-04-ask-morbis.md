# P4-04: the Ask bar (Morbis)

## 1. Goal
Ask a question inside ChargeOps and get an answer from live data. Plan: `docs/plans/P4-04-ask-morbis.md`.

## 2. Done
- `/ask` chat page (box pinned at the bottom), bar on Home with typing examples, Ctrl K.
- `Morbis::Answer/History/ToolAdapter/Card`, `AskJob`, `ruby_llm` gem, key passed by `compose.yml`.
- Result tables with a source link; approval cards in the chat.

## 3. Decisions
- Model `gemini-4-hydrogen` (Arjun's choice), spare `gemini-3.6-flash` (decision 0002).
- Chat is kept in Redis for 1 hour. No database change.
- An answer with none after 2 minutes shows as failed.

## 4. Checks
- RSpec, RuboCop, Brakeman clean (RSpec 275 at the last full run).
- Real Gemini: "What is KR-12 doing right now?" answered with its card. "Restart it." made an
  approval card; declined in the browser, nothing sent.

## 5. Problems
- The free models are often busy (503 or timeout). The chat says so and offers Try again.
- Waiting can reach 90 seconds before it gives up.

## 6. Left to do
"Explain this", morning briefing, daily limit, 20 test questions. Arjun to try Morbis.
