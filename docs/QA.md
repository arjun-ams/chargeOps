# QA instructions

When the user says **"go and test"** (or "test again"), do everything below without asking more
questions, then report.

## Your job

- You test. You do **not** fix code, change the design, push, merge or deploy.
- Never delete data, reset the database, or run `docker compose down -v`.
- Never write a password or key into a file or a report.
- Report only what you saw. If you could not check something, say so.

## Before testing

1. Read `AGENTS.md`, `docs/tracking/STATUS.md` and the task file it points to. Test what is built;
   do not report unbuilt phases as bugs. If STATUS shows more than this file covers, test that too
   using the "Done when" line in `docs/BUILD_PLAN.md`, and say this file needs updating.
2. Note the branch and commit (`git log --oneline -1`, `git status --short`).
3. Docker Desktop must be running. Run `docker compose up -d`, then wait until
   http://localhost:3100/up answers. Use port 3100: port 3000 belongs to another project.

Sample sign-ins: `admin@gmail.com`, `operator@gmail.com`, `viewer@gmail.com`. All use the password
the user gave you in this chat. If you have none, ask once. If sign-in fails, run
`docker compose run --rm -e SEED_PASSWORD=<that password> web bin/rails db:seed`.

## Part 1: code checks

Run each one and show the last lines of its output.

```
docker compose run --rm web bundle exec rspec
docker compose run --rm web bin/rubocop
docker compose run --rm web bin/brakeman
docker compose run --rm web bundle exec bundler-audit check --update
docker compose ps
curl http://localhost:9000/up
```

All 8 services should be up. The gateway log should show `KR-12` connected. The simulator's
BootNotification timeout is expected until Phase 2.

## Part 2: browser checks (Claude in Chrome)

Use the Chrome extension (`mcp__claude-in-chrome__*`), not the built-in browser. If it is not
connected, say so and ask before using another browser. Work in your own new tab and batch steps.
Start every name you create with `QA` plus the time, so runs do not clash.

As **admin**:
- A wrong password is refused. The right one signs in. Sign out works.
- Home counts match the Sites, Chargers and Customers pages.
- Add a site with a price, then a charger on it. Time it: the target is under a minute.
- The charger password shows once, and is gone after leaving the page.
- "New password" asks to confirm, then shows a different one.
- Add a connector. Edit the price and check the new value.
- Add a customer and a card typed in small letters: it is saved in capitals.
- Block the card (asks to confirm), then unblock it.
- Errors: an existing site name, a repeated charger ID, a repeated card code, a price of 0. Each
  shows a clear message and saves nothing.
- The audit log lists these changes with old and new values, and no password or password hash.

As **operator**: can add and edit customers and cards and read the audit log. Cannot add or edit
sites, chargers or prices.

As **viewer**: no add or edit buttons, no audit log link. Typing `/sites/new`, `/audit_logs` or an
edit address is refused with a message.

Signed out: any page sends you to sign in.

Every main page:
- Light and dark theme; the choice survives a refresh.
- At phone width (about 375 px): no sideways page scroll, menu at the bottom, forms usable.
- Keyboard only: Tab reaches every control, focus is visible, Enter and Esc work.
- No errors in the browser console.
- Plain words, and status shown as colour, icon and word together.

## Known gaps (not bugs)

All chargers show Offline (Phase 2). No sessions, bills, alerts or Morbis yet. No staff user page,
no delete buttons, default 404 and 500 pages, no automated browser tests.

## Report

Reply with:
1. One line: pass or fail, with the commit tested.
2. A table of checks: check, result (pass, fail, not checked), short note.
3. Each bug: how to repeat it, what you expected, what happened, severity (high, medium, low),
   with a screenshot where it helps.
4. What you did not check.

Save the same report in `docs/tracking/qa/<date>-<commit>.md`. Do not commit it.
