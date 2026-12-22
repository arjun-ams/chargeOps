# P4-06: morning briefing

## 1. Goal
Home opens with what happened overnight and what to do. Plan: `docs/plans/P4-06-morning-briefing.md`.

## 2. Done
- `daily_summaries` table (as in DATABASE_DESIGN), `DailySummary`.
- `Briefings::Numbers/Write`, `MorningBriefingJob` (08:00 IST, catch-up from the minute job).
- Card on Home, live when written; audit log entry.

## 3. Decisions
- Window: yesterday 00:00 to today 08:00.
- If the AI fails, the numbers are saved alone (`llm_model` "none").
- No Slack; `posted_at` stays empty. Tests get no Gemini key.

## 4. Checks
- RSpec 289, RuboCop, Brakeman clean.
- Real briefing written by `gemini-4-hydrogen` and seen on Home. The 08:00 timer itself has not
  been watched; the catch-up path wrote it.

## 5. Problems
None.

## 6. Left to do
Daily limit, 20 test questions.
