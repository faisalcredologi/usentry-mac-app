# uSentry — logo options (5 directions)

Brief: read-only network sentry for UniFi. The mark must read as "watching, not touching" — one clear silhouette at 32px, calm trust, and a home on both light and dark Dock backgrounds.

Every option is a hand-built vector (plain SVG, 1024px squircle): the source is `option-N-*.svg`, the render is `preview/option-N-*.png`. Regenerate with `make_logos.py` (SVG) then any SVG-to-PNG renderer. Vision-checked in light and dark contexts via a DeepSeek V4.1 Flash 1214 subagent.

| # | Name | Idea | Vision score | Notes |
|---|---|---|---|---|
| 1 | **Tile Shield** (evolution) | The existing AppMark refined: four dashboard tiles interlock into a shield (white / silver / slate / signal orange) on charcoal-navy. Continuity with the current icon. | 4/5 | Confident and distinctive; graphite tile lightened to separate from the navy tile. |
| 2 | **Signal Shield** | Teal-cyan shield with three dark radar arcs opening upward from one orange dot — the sentry listening quietly. | **4.5/5** | Strongest: simplest, boldest, legible at 16–32px. |
| 3 | **Beacon Shield** | Off-white shield holding a navy lighthouse tower, amber lamp and two amber beams. | 3.5/5 | Warm and attractive; busiest of the five, beams softer at small sizes. |
| 4 | **Keyhole Shield** | Graphite shield with a keyhole cutout (read-only lock) and an orange dot above it, on cool blue-grey tile. | 3.5/5 | Clean and native, but the keyhole is a familiar security trope. |
| 5 | **uS Monogram** | White "uS" lettermark on indigo, faint centred shield behind, cyan underline. | 2.5/5 → fixed | After the fix: whole centred shield, centred letters and underline; needs a final size check. |

## Recommendation
- **Primary: 2 (Signal Shield)** — the vision review's strongest pick; network meaning and shape in one mark.
- **Runner-up: 1 (Tile Shield)** — the safe evolution if continuity with the current icon matters most.

Each render is a direction, not a final lockup: a final logo still needs a wordmark pairing, a 16/32px check, and light/dark Dock previews.
