# P0-02: Design six screens

## 1. Goal
Finished designs for home, charger, live session, alerts, Ask bar, and home on a phone.
Source: BUILD_PLAN "Phase 0" and "Look and feel".

## 2. Plan
1. Static HTML mockups in `docs/design/`, no build step, sample data only.
2. One stylesheet with colour, type and spacing tokens (P0-03 turns these into the Tailwind theme).
3. Dark and light themes; status shown as colour, icon and word; one main button per screen.
4. Check each screen in the browser: dark, light, 390 px wide.
5. Arjun reviews.

## 3. Done
- `docs/design/`: `index.html` lists home, charger, live session, alerts, Ask bar, home on a phone.
- `theme.css` holds the colour, type and spacing tokens. `app.js` holds menu, icons, status words.

## 4. Decisions
- Plain HTML and CSS, no build step: opens by double-click and lives with the code.
- Accent is electric blue-violet (#6c7bff dark, #3b48e0 light), distinct from all status colours.
- System font. No web fonts or libraries.
- "Restart charger" is used for Reset (plain words).

## 5. Checks
- Browser at 1280 px and 375 px, dark and light: no console errors after fixes.
- 375 px: no sideways scroll; one main button on each of the five app screens.
- Restart, Decline and Theme buttons behave as drawn; home shows 20 chargers.
- Computed contrast, status and text colours: lowest 4.67 to 1; button text 5.47 or more.
- Not checked: a real phone, keyboard-only use, screen reader.

## 6. Problems
- A global named `top` or `status` clashes with browser built-ins.
- The app's file preview does not load local scripts; serve the folder to check it there.

## 7. Left to do
Arjun's review. Then tick the task in BUILD_PLAN.
Not designed yet: loading, empty and error screens (phases 1 and 5), Viewer role, AI unavailable.
