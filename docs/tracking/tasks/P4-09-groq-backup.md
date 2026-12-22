# P4-09: Groq backup

## 1. Goal
Morbis still answers when Gemini cannot. Plan: `docs/plans/P4-09-groq-backup.md`.

## 2. Done
- `Morbis::Brain` (Gemini, then Groq), used by the chat and the briefing.
- 3 tool rounds, then an answer from what was read. No retries on Gemini.
- Viewers get a polite refusal for restarts; fault answers always link to the charger.

## 3. Decisions
Decision 0003. Groq is not asked to send its reasoning (it rejects it on the next call).

## 4. Checks
- RSpec 300, RuboCop, Brakeman clean.
- Real Groq: "Why did KR-12 fail last night?" (Operator) matched the database: offline twice.
  "Restart KR-12." (Viewer) was politely refused; nothing sent.
- The link added after that run was checked with the real tool data, not asked again.

## 5. Problems
Groq's real free limits are not confirmed.

## 6. Left to do
Same question from Claude Code through MCP.
