# P0-03: Save the colours, text sizes and spacing as a Tailwind theme

## 1. Goal
The approved look as a Tailwind theme the Rails app can use unchanged.
Source: BUILD_PLAN "Phase 0" and "Look and feel"; values from `docs/design/theme.css`.

## 2. Plan
1. Write `docs/design/tailwind.css` (Tailwind 4 `@theme`), light by default.
2. Keep it standalone: `web/` does not exist yet. P0-04 moves it into the app.
3. Check every colour matches the mockups.
4. Compile it with Tailwind to prove the classes are generated.

## 3. Done
- `docs/design/tailwind.css`: colours (light default, `data-theme="dark"`), fonts, text sizes,
  spacing, radii, shadows, three animations, `bg-wash` and `bg-nav`.

## 4. Decisions
- Standalone file until P0-04 creates `web/`.
- `@theme inline` over `--co-*` variables, so one class works in both themes.
- Tailwind's default colours are removed, so only ChargeOps colours can be used.
- Component styles (tiles, glass cards, map) stay in the mockups until Phase 1 ViewComponents.

## 5. Checks
- 46 colour values compared with `theme.css` by script: 0 mismatches.
- Compiled with tailwindcss 4.3.5 in a temporary folder: 41 expected classes generated;
  `bg-red-500` absent as intended.
- Not checked: how it looks in a real page (no app yet).

## 6. Problems
None.

## 7. Left to do
Nothing here. P0-04 moves the file into `web/app/assets/tailwind/`.
