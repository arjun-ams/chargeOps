# P4-06 plan: morning briefing

Status: **waiting for Arjun's OK. No code yet.**

## Goal
At 08:00, Home opens with what happened overnight and what to do first.

## What you will see
A card at the top of Home:

> **Morning briefing, 23 December**
> Yesterday was mostly normal. KR-12 went offline 13 times, the most of any charger.
> **Do first:** 1. Check KR-12's network. 2. …
> Faults 2 · Offline drops 13 · Stuck charges 0 · Charges 41 · Revenue ₹…

## Logic
1. **Our code counts, the AI only words it.** It adds up yesterday and the night up to 08:00:
   faults, offline drops, stuck charges, finished charges, energy, revenue and the worst chargers.
2. Gemini gets those numbers and writes a few sentences and up to 3 things to do.
3. The numbers are saved with the text and shown under it, so you can check the AI.
4. One briefing per day. If the computer was off at 08:00, it is written when the app next runs.
5. If Gemini fails (tried twice), the card shows the numbers alone, with no AI text.

## Where it is stored
A new `daily_summaries` table, **exactly as already in `DATABASE_DESIGN.md`**. `posted_at` stays
empty, because Slack is not being done now.

## To build
| Part | Job |
| --- | --- |
| Migration and `DailySummary` | The table |
| `Briefings::Numbers` | Counts, with no AI |
| `Briefings::Write` | Asks Gemini and saves |
| `MorningBriefingJob` | 08:00 India time, plus the catch-up |
| `BriefingCardComponent` | The card on Home |

No new gems.

## Rails idea
A recurring task in `recurring.yml`, run by Solid Queue, is like `@Cron` in NestJS.

## What leaves your computer
The counts and charger IDs go to Google. No names, emails or phone numbers. One request a day.

## Who sees it
Admin, Operator and Viewer.

## Checks
Tests with the pretend Gemini: the counts, one per day, the Gemini failure, the card. Then write
one real briefing with your key.

## Not in this task
Slack or email, older briefings on screen, the daily spending limit, the 20 test questions.
