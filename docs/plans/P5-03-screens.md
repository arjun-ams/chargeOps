# P5-03 plan: loading, empty and error screens

Status: **waiting for Arjun's OK. No code yet.**

## Goal
No page leaves you wondering: it says it is working, that there is nothing yet, or what went wrong.

## Already good
Most lists have an empty message, forms show errors beside the field, and Home, charger and
session pages say "Live updates paused" when the connection drops.

## Gaps found, and the fix
| Gap | Fix |
| --- | --- |
| "Page not found" and crash pages are Rails' plain ones | ChargeOps pages in light and dark, with a **Back to Home** button |
| Many buttons give no sign they were clicked | "Saving…", "Sending…", "Blocking…" and so on, on each one |
| The bar at the top appears only after half a second | Show it almost at once |
| Ask page says nothing if the connection drops | The same "Live updates paused" line |
| "Thinking…" stays for ever if no answer comes, until you refresh | After 2 minutes it says so, with **Try again** |
| Home shows no briefing card before 08:00 | One line: "Today's briefing arrives at 08:00." |

## Rails idea
The files in `public/` are plain HTML that is served even when the app itself is broken, so they
carry their own styles. In Node terms, a static fallback page.

## Where it is stored
**No database change, no new gem.**

## Checks
Tests for the new messages and that every button has its waiting text. Then look at the pages on
your running app. No AI requests are needed.

## Not in this task
Phone, keyboard, contrast and motion (P5-04), and the rest of Phase 5.
