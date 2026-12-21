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
- Final look: burgundy and white, asked for by Arjun (replaces the blue accent above); white is the default. Dark theme kept (BUILD_PLAN), tinted
  burgundy. Fault is orange-red so it is not mistaken for the burgundy accent.
- Arjun then asked for more burgundy: blush wash over white, burgundy side menu, headings and card
  edges. This goes beyond BUILD_PLAN "accent only for energy and main actions"; update that rule
  once the look is approved.
- System font. No web fonts or libraries.
- "Restart charger" is used for Reset (plain words).

## 5. Checks
- Browser at 1280 px and 375 px, dark and light: no console errors after fixes.
- 375 px: no sideways scroll; one main button on each of the five app screens.
- Restart, Decline and Theme buttons behave as drawn; home shows 20 chargers.
- Computed contrast, light theme text on surfaces and wash: lowest 4.92 to 1; menu 8.24.
- Not checked: a real phone, keyboard-only use, screen reader.

## 6. Problems
- A global named `top` or `status` clashes with browser built-ins.
- The app's file preview does not load local scripts; serve the folder to check it there.

## 7. Left to do
Nothing. Arjun approved the designs.
Not designed yet: loading, empty and error screens (phases 1 and 5), Viewer role, AI unavailable.

## Redesign: futuristic look (Arjun was not satisfied with the flatter burgundy version)
- Added: live network map on home, glass panels, aurora and grid background, pointer light,
  command bar with orb, charging ring with a counting meter, streaming Ask answer.
- Map links move only where a charger is charging. Reduced motion turns movement off.
- Approved by Arjun. BUILD_PLAN and AGENTS.md UI rules updated to match.
- Checked at 1280 and 375 px, light and dark: no script errors, no sideways scroll, 20 map nodes.
- Not checked: speed on a weak device, contrast over the moving background, keyboard on the map.
- Home Ask bar, after two rejected versions: a plain text field with a send button. Ctrl K focuses
  it, Enter opens the sample answer on the Ask screen.
- The empty Ask box types example questions and erases them, as in the earlier design. A dropdown
  of suggestions was tried and rejected.
- Ask screen rebuilt as a chat: conversation scrolls, input pinned at the bottom, Enter sends,
  Shift+Enter adds a line. Typed questions get a fixed "mockup" reply.
- The assistant is named "Morbis" (chosen by Arjun). The name replaces the orb on replies.
