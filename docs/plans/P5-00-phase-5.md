# Phase 5 plan: polish and launch

Status: **only P5-03 is to be done for now (Arjun, 22 Dec 2026).** Each task gets its own plan first.

**Done when** (BUILD_PLAN): someone who has never seen it understands Home in 30 seconds, and
every test scenario in the PRD passes.

## Tasks, in order
| # | Task | What it means | New things needed |
| --- | --- | --- | --- |
| P5-01 | Scenarios and browser tests | Run every PRD scenario, fix what fails; one browser test per main journey (none exist yet) | A browser test gem and Chrome in Docker |
| P5-02 | 20 chargers together | Run the whole fleet and prove no session is lost or doubled | None |
| P5-03 | Loading, empty and error screens | Go through every page, add what is missing | None |
| P5-04 | Phone, keyboard, contrast, motion | Check every page and fix | Arjun's real phone on the same Wi-Fi |
| P5-05 | Chaos script | One command causes faults, disconnects and stuck charges | None |
| P5-06 | Demo login | Read only, few AI questions, cannot make AI access tokens | None |
| P5-07 | README | Diagrams, decisions, setup steps | None |
| P5-08 | Demo video | I write the 2 to 3 minute script; Arjun records | A screen recorder |

Scenarios come first, so problems show before the polish. The video comes last.

## "Launch" without a server
There is no server or domain yet, so this phase ends with the app **finished on this computer**.
Going online is the two deploy tasks left in Phase 0, and can be done at any time after.

## Cannot pass as written
Two PRD scenarios expect a **Slack alert**. Slack is put off, so they pass if the alert shows in
the app.

## Left over from Phase 4
- MCP tried from Claude Code (Arjun).
- The 20 test questions: skipped, still needed before a release.
