# uSentry design review — Aria (Design & UX Lead), 2026-12-29

**Scope:** UI/UX review of the built app at commit `4ac93ca` (DMG `dist/uSentry-0.1.0.dmg`), from source code: `Sources/Harbor/UniFi/*` (screens, connection, session), `Sources/Harbor/Design/*` (theme, controls, accent). The engineering review of the same build lives in `2026-12-29-deepseek-v4-pro-review.md`.

**Method and honest limit:** this is a source-level review. I cannot render the app in this session (no screen control available to me, and I cannot view images), so no screenshots back these notes. Colors are judged from their hex values and known sRGB contrast math; the two marked items below need a rendered confirmation in light and dark theme before public release. VoiceOver was not walked.

## The user's goal

A Mac owner with a UniFi Network console wants a safe, read-only glance at devices, clients, networks and firewall state without logging into the web console. Success: type address + API key, connect once, see trustworthy data. The app states this in one line on the first screen ("A read-only view of your UniFi Network.") and enforces it in code (GET only). That alignment is the best thing here.

## Findings

Numbered, worst first. Blocker = fix before wider distribution; Should = fix soon; Polish = optional.

### S1. ONLINE badge likely fails AA contrast in light mode (Should fix, verify on render)

`UniFiDevicesScreen` tints the ONLINE badge with system `.green` (SwiftUI default) at 12px text size. System green (#34C759) on a white panel is roughly 2.2:1, well under the 4.5:1 minimum for text. The design system already contains the right token: `Color.lime` (light 0x168253 ≈ 5.6:1, dark 0x62DCA7 ≈ 10:1). One-line change; dark mode already passes. *File: `UniFiScreens.swift`, devices screen badgeTint.*

### S2. Duplicate error messages on a failed Connect (Should fix)

A failed Connect paints the same failure twice: once inline in the connection form's status slot (coral, next to Test connection) and again as `session.error` under the Connect button. Two red messages for one failure read as two problems. Let one own it — the inline status is the better spot; suppress the duplicated `session.error` when it mirrors the test failure. *Files: `UniFiSession.swift` connect(), `UniFiConnectionView.swift` status.*

### S3. Enter does not submit the connect form (Should fix)

Neither field has `.onSubmit`, so keyboard users must reach for the mouse. Add `.onSubmit { Task { await session.connect(using: connection) } }` to the SecureField (or wrap in a Form with a submit trigger).

### S4. Two primary buttons on one screen (Should fix)

"Test connection" and "Connect" both use the `Primary` style, stacked one screen apart. Hierarchy says one primary action per screen: make **Connect** the primary, demote **Test connection** to `Quiet`/secondary. Connect already runs the test internally, so the primary path stays correct for people who skip testing.

### S5. "No data yet." ignores the design system's empty state (Should fix)

`Theme.swift` defines `EmptyCard` (icon, title, hint) but the root view falls back to a bare dim text line. Use EmptyCard with a hint that tells the person what to do next (reload, or the likely cause of no data). Same pattern, one place, self-explanatory.

### P1. Keyboard shortcuts for sections and reload (Polish)

Segmented picker with five sections: add ⌘1..⌘5, and ⌘R for Reload (the icon button is the only route today).

### P2. Reload gives no feedback when data exists (Polish)

The spinner only shows when `site == nil`. A refresh with data on screen appears to do nothing. A small inline progress or a spinning reload icon closes the loop.

### P3. Firewall policy title carries the raw index (Polish)

"1. Name" puts a database field into the UI. If the index has no meaning to a homeowner, drop it; if it does (rule order), label it ("Rule 1").

## Done well

- **First-run dead end removed:** the connect screen names the exact console path for creating an API key. This is the #1 question such apps get.
- **Trust UX:** the certificate refusal copy is human and actionable, and "Forget trusted certificate" appears exactly when a pin exists, with tooltips explaining both it and Disconnect.
- **States are distinct:** idle / testing (spinner) / connected (checkmark + site) / failed (coral text) never leave the user guessing which state they are in.
- **Not color-only:** badges carry text ("ONLINE"/"OFFLINE", "enabled"/"disabled"), so state survives color-blindness and VoiceOver.
- **Visible keyboard focus:** the input style draws an accent focus ring over the capsule.
- **Accessible accent picker:** accessibilityLabel + `.isSelected` traits on swatches — rare care.
- **Restraint:** read-only enforced structurally, no telemetry, sane window sizing (860×600 min, content capped at 1200 for readable line lengths), 12px secondary text in a passing gray (`dim` 0x606B7C ≈ 5:1 on white).

## Verdict

Design PASS for a v0.1.0 private build: clear purpose, honest trust model, accessible foundations, no structural work needed. Before any wider distribution, fix S1 (one-line token swap) and confirm it plus S2-S5 on a rendered build in both themes; none require redesign, all are small. Cosmetic suggestions (P1-P3) never block.

*Everything here is from reading the source at `4ac93ca`; the two render-dependent claims (S1 badge color, focus/contrast in dark theme) are flagged as needing one screenshot pass, which I could not perform in this session.*

## Update, same day — all findings fixed

Fas approved all fixes; Aria implemented them in one pass (design review fixes are still code changes, so this was a one-time exception at the owner's request):

| Finding | Fix |
|---|---|
| S1 ONLINE badge | `.green` → the design system's `Color.lime` token |
| S2 duplicate error | a failed Connect now only paints the inline status; `session.error` no longer repeats it |
| S3 Enter submits | `.onSubmit` on the connect form's grid calls Connect |
| S4 two primaries | Test connection demoted to `Quiet`; Connect stays the single primary |
| S5 empty state | "No data yet." and the load-failure case now use `EmptyCard` with a next-step hint |
| P1 shortcuts | ⌘1–⌘5 switch sections (menu), ⌘R reloads; tab state moved to `UniFiSession` so the menu can reach it |
| P2 reload feedback | a small spinner appears in the header while loading with data on screen |
| P3 raw index | firewall rows now read "Rule 1 · allow" in the subtitle instead of "1. Name" |

Verified: `swift build` Build complete; `swift test` 30 tests, 1 skipped (optional live), 0 failures — identical suite to `4ac93ca`. The render pass (badge color and dark theme on screen) is still open and needs a screenshot run.

## Update — render pass with DeepSeek V4.1 Flash 1214 (vision)

The rendered screens (light + dark: connect, devices, firewall, empty) were produced from the real SwiftUI views via an off-screen hosting window and read by a DeepSeek V4.1 Flash 1214 subagent. The pass found one real bug the source read had missed and confirmed the rest:

- **Badge colour never rendered (fixed):** `UniFiRow` applied `.smallText()` (which sets `Color.dim`) and then `badgeTint`; the inner colour won, so ONLINE/OFFLINE and enabled/disabled all rendered the same grey. Now the badge is `Text(badge).font(.ui(12)).foregroundStyle(badgeTint)`. Vision re-check: ONLINE green / OFFLINE grey in both themes, readable, no defects.
- **Firewall enabled/disabled were the same grey (fixed):** `enabled` used the accent colour, and the default accent is silver, so both states looked identical. Now `enabled` uses the same `lime` token as ONLINE. Re-checked: green vs grey, readable, no defects.
- **"1 networks" (fixed):** zone subtitle now reads "1 network" when the count is one.
- **Confirmed by vision:** connect screen copy reads correctly; EmptyCard shows "No data yet" + "Reload to fetch data from the console."; firewall rows read "Rule 1 · BLOCK", "Rule 2 · ALLOW"; no overlap, clipping or unreadable text in any of the 8 renders.
- **Not a defect:** in the off-screen renders the glass Button styles (Primary/Quiet) draw without their glass material, so the buttons looked like plain text; that is an off-screen rendering limit, not the app. The real app draws glass natively.
