# P1-01: Phase 1, foundation

## 1. Goal
Staff can log in and set up the whole network by hand. Source: BUILD_PLAN "Phase 1".
Arjun asked to work locally: no server, deploy tasks of phase 0 are put off.

## 2. Plan
Login and roles, tables, app frame and components, network pages, customers, audit log,
sample data, then the "Done when" test.

## 3. Done
All eight Phase 1 tasks. Login and tables are one commit, everything else a second one
(the pages, frame and audit log depend on each other).

## 4. Decisions
- Admins change sites, chargers and prices. Admins and operators change customers and cards.
- The audit log is readable by admins and operators.
- A charger's password is 40 hex characters, hashed with bcrypt over the hex text. The
  Phase 2 gateway receives decoded bytes, so it must hex-encode them before comparing.
- The password page is rendered directly, never stored in a cookie. "New password" replaces it.
- Removed Rails' password-reset pages: the app sends no email.
- No delete buttons for sites, chargers or customers.

## 5. Checks
- RSpec 85 examples, 0 failures; RuboCop, Brakeman, bundler-audit clean.
- Every route: admin passes a policy, visitors go to sign-in, a viewer changes nothing.
- Browser, admin: new site plus charger in 16 s (automated typing); password shown once.
- Browser, viewer: no add or edit buttons; the edit address is refused.
- 375 px dark theme: no sideways page scroll (wide tables scroll inside their card).
- Not checked: keyboard-only use, screen reader, real phone, the new commits on GitHub.

## 6. Problems
- No browser tests yet: they need the `capybara` gem, which is not in the docs.
- No page to manage staff users (PRD gives this to admins; not in the Phase 1 list).
- 404 and 500 screens are still the Rails defaults.

## 7. Left to do
Arjun's OK on Phase 1.
