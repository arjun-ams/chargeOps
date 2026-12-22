# P4-07: daily AI limit

## 1. Goal
A daily cap on questions to Morbis. Plan: `docs/plans/P4-07-daily-limit.md`.

## 2. Done
- `Morbis::Allowance` (Redis counters), checked in `Morbis::Start`.
- "N of 30 questions left today" under the chat box.
- 30 per person, 100 in total; `MORBIS_USER_LIMIT`, `MORBIS_DAILY_LIMIT`.

## 3. Decisions
- Counts questions, not money. A refused question leaves the current chat alone.

## 4. Checks
- RSpec 292, RuboCop, Brakeman clean.
- Not seen on screen: the browser pane would not open the page.

## 5. Problems
None.

## 6. Left to do
20 test questions.
