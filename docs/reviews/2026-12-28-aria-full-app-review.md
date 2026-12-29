# uSentry — full-app design review (all screens and states)

Reviewer: Aria, Design & UX Lead. Date: 2026-12-28. Revision reviewed: `00de5b2` (working tree clean; harness removed after use).
Method: every screen was rendered off-screen from the real SwiftUI views (light + dark, default 1100x760 and minimum 860x600 window, plus OLED), then read by a DeepSeek V4.1 Flash 1214 vision subagent; findings were checked against the source. Review frame: the Astryx `is-my-code-good` rubric, adapted from React/Astryx surfaces to this native SwiftUI app (components over primitives, semantic tokens over hardcoded values, theme-agnostic, states and content, accessibility).

## Scope and evidence

| Surface | What was rendered | Result |
|---|---|---|
| Connect screen | idle, connected, failed, light + dark | copy correct, no clipping; status colours wrong (see S1, S2) |
| Root shell + 5 sections | Overview, Devices, Clients, Networks & Wi-Fi, Firewall at 1100x760, light + dark | layout clean, badges readable, long strings fit |
| Minimum window | all 5 sections at 860x600, light | no clipping, no badge collision; pages fill ~95% height |
| Root states | load error (light/dark), loading (light) | error text renders grey; duplicate error message (S1, P1) |
| OLED theme | Overview, Firewall | consistent, badges readable, reload button clearly drawn |
| Long content | 52-char device name, 38-char model + IP + firmware, 43-char network, 44-char policy | fit on one line at 860 and 1100; no wrap/truncation |

Not inspected: VoiceOver / keyboard order in a live window, toolbar Disconnect, and the glass material of `Primary()` / `Quiet()` buttons. Off-screen rendering does not draw macOS glass, so button fill and icon contrast for those controls cannot be judged from these images (the OLED branch, which draws its own capsule, renders correctly).

## Rubric result

| Category | Verdict | Evidence |
|---|---|---|
| Fits the app and its task | good | five sections map 1:1 to the read-only UniFi data; picker + reload + ⌘1–⌘5; connect form states one clear path |
| Reuse and consistency | needs work | status colours are lost in three places because `.smallText()` sets `Color.dim` and wins over the outer `foregroundStyle` (same cascade family as the badge bug fixed in `2cee3d7`) |
| States and content | needs work | load failure shows the same message twice (banner + empty card) and no retry in the card; loading spinner sits top-left |
| Layout and responsive | good | no clipping or overlap at 1100 or 860; long strings stay on one line; cosmetic empty grid cell on Overview at 860 |
| Theming | good | light/dark/OLED consistent; ONLINE / enabled lime, OFFLINE / disabled grey, readable in all three |
| Accessibility | not inspected (live) | rendered contrast of badges is fine; meaning of error states currently relies on text only because the colour is lost (S1) |
| Code health | good | 30 tests pass, 1 skipped (optional live); no hardcoded colours in the reviewed screens (`Color.lime`, `.coral`, `.amber`, `.dim` tokens) |

## Findings

### Should fix

1. **Status colours never show (grey instead of amber / red).** `smallText()` is `font(.ui(12)).foregroundStyle(Color.dim)`; an outer `foregroundStyle` cannot override it. Affected:
   - load-error banner, `UniFiScreens.swift:35-37` — `.smallText().foregroundStyle(Color.amber)` renders slate-grey (confirmed in `state-error-light/dark`);
   - connect failure, `UniFiConnectionView.swift:44` — `.smallText().foregroundStyle(Color.coral)` renders grey (confirmed in `connect-failed-light/dark`);
   - session error under Connect, `UniFiSession.swift:90` — same.
   Fix: `Text(...).font(.ui(12)).foregroundStyle(tint)` (as done for the row badge in `2cee3d7`), or add `smallText(_ color: Color = .dim)`.
2. **Success status has no success colour.** `Connected — Home` (`UniFiConnectionView.swift:39`) is neutral grey with a check icon only. Use the same `lime` token as ONLINE / enabled so success and failure are distinguishable at a glance.

### Polish (non-blocking)

1. **Load failure repeats the message.** With no site, the card hint is the same error as the banner above it. Show the banner only when `store.site != nil` (stale data with a refresh error); the empty card already carries the message on first-load failure.
2. **No retry in the error card.** The only retry is the header reload icon. A `Try again` button in `EmptyCard` (or making the card's icon button actionable) would make the dead end recoverable in place.
3. **Loading spinner placement.** The content spinner is padded 40pt from the top-left, not centred; centre it in the content area.
4. **Clients rows have an empty right half.** Devices and Firewall end with a right-aligned status; Clients do not. Consider a quiet type badge (`WIRED` / `WIRELESS`) or nothing — cosmetic only.
5. **Reload button sits next to the picker, not at the trailing edge.** On a wide window there is a large gap to its right. Fine as a grouped control; right-align it if the row is meant to read as toolbar.
6. **Overview 7 cards in a 3-column grid at 860px** leaves one empty cell. Cosmetic; acceptable for an adaptive grid.
7. **API key placeholder (`X-API-Key`)** reads like prefilled text in a render; it is a placeholder and masked dots appear once typed. Consider a lighter placeholder style so an empty field is unmistakable.

## Verified good

- Every section's rows, badges, headings and counts match the data fixture; ONLINE / enabled lime and OFFLINE / disabled grey are readable in light, dark and OLED.
- Long names, models, network names and policy names do not collide with badges, wrap or clip at 1100 or 860 width.
- Firewall subtitle reads `Rule 1 · BLOCK`, `Rule 2 · ALLOW`, `Rule 3 · ALLOW`; zone subtitles read `1 network` / `2 networks`.
- Error state now draws the warning icon, banner text and `Could not load data` empty card; loading draws the header spinner and content spinner.
- Connect screen copy, helper sentence and field labels read correctly; `Forget trusted certificate` is hidden when no certificate is pinned (source check).
- Light and dark renders are structurally identical; OLED uses the pure-black page with outlined cards.

## Suggested next step

Send S1 and S2 to Kaiss with the line references above; P1–P3 are quick follow-ups in the same pass. No production code was changed by this review.
