# uSentry x Astryx — logo options and full-app review

Astryx is a React / StyleX design system CLI (`astryx` 0.7.11). It is not an image or logo generator: it has no logo command, no raster output and no illustration maker, so it cannot paint icon concepts the way an image model would. What it does provide, and what this folder uses, is:

1. **A palette generator** — `astryx theme palette generate` turns seed colours into 21 light + 21 dark shades per family (OKLCH). Run with `palette.config.json` (`signal #FF7A2F`, `watch #22C7B8`, `ink #111827`) it produced `usentry.palette.ts`.
2. **Tokens used for the logo marks** — the five marks below are hand-built SVG vectors coloured only with those generated shades:
   - ink 15 `#12234c`, ink 5 `#050f29` (tile)
   - watch 60 `#1da69a`, 70 `#43c2b4`, 80 `#87d8cd`, 95 `#d4faf4`
   - signal 70 `#fe8546`
3. **An Astryx-rendered board** — `board/Board.tsx` lays the five options out with Astryx components (`Theme`, `Layout`, `LayoutContent`, `VStack`, `HStack`, `Grid`, `Card`, `Text`, `Heading`) and the neutral theme; `board-shot.mjs` screenshots it in light and dark.
4. **The review rubric** — `astryx docs is-my-code-good` (understand the app, apply the rubric, collect evidence, verify and repeat) framed the full-app review in `docs/reviews/2026-12-28-aria-full-app-review.md`.

## Five options (vision-checked with DeepSeek V4.1 Flash 1214)

| # | Name | Idea | Vision score | Notes |
|---|---|---|---|---|
| 2 | **Sentry Eye** | Almond eye, teal iris, signal-orange pupil | **4.5 / 5** | Strongest: boldest silhouette, readable at 32px; iris trimmed so pale lids show. |
| 1 | **Watch Ring** | Teal scanning ring with a signal bead in its open gap | 4 / 5 | Distinctive; gap widened so the dot floats clear of both caps. |
| 4 | **Node Web** | Teal triangle of three watched nodes around an orange hub | 4 / 5 | Clean network read; connecting lines thin out at 32px. |
| 5 | **Sentry Chevrons** | Three stacked rank chevrons, top one orange | 4 / 5 | Bold; stack recentred; middle chevron lightened to separate from the bottom. |
| 3 | **Trace S** | Bold S as one signal trace, teal top, orange bottom | 3 / 5 | Two-tone hard split fixed; light dot restored at the top terminal. |

Recommendation: **2 Sentry Eye** as primary, **1 Watch Ring** as runner-up. Compare with the earlier five options in `../logo-options/`.

## Files

- `palette.config.json`, `usentry.palette.ts`, `usentry.palette.receipt.json` — Astryx-generated palette
- `make_astryx_logos.py` — generator for the five SVG marks in `logos/`
- `render.mjs` — SVG to PNG previews in `preview/` (light and dark backgrounds)
- `board/` — Astryx page, its build (`node build.mjs`) and the embedded `board.html`
- `board-shot.mjs` — board screenshots (`preview/astryx-board-light.png`, `preview/astryx-board-dark.png`)

## Regenerate

```bash
astryx theme palette generate palette.config.json --out usentry.palette.ts
/opt/homebrew/bin/python3 make_astryx_logos.py
node render.mjs
(cd board && node build.mjs) && node board-shot.mjs
```
