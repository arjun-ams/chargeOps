# P4-05: "Explain this" on alerts

## 1. Goal
One click on an alert and Morbis explains it. Plan: `docs/plans/P4-05-explain-this.md`.

## 2. Done
- `Alerts::Question`, `Morbis::Start`, `AlertExplanationsController`, button on alert lists.
- Morbis may use general charger knowledge for cause and advice, labelled as not confirmed.

## 3. Decisions
- A click starts a new chat. No button for the app-delay alert or in the bell panel.

## 4. Checks
- RSpec 284, RuboCop, Brakeman clean.
- Real Gemini: explained a KR-12 fault alert from live data (asked from the server side, as
  Operator). The button was not clicked in a browser.

## 5. Problems
None.

## 6. Left to do
Morning briefing, daily limit, 20 test questions. Arjun to try the button.
