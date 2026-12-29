# uSentry 0.1.0 — full review by DeepSeek (deepseek-v4-pro:cloud), 2026-12-29

Packet: all sources, tests and sanitized live fixtures (57k chars). Model verdict below, followed by independent verification.
## Verdict

**fix-first** — The core API integration is solid and the app is genuinely read-only, but there are release-blocking issues: the package/module naming is inconsistent with the product (`Harbor` vs `uSentry`), the build script produces an unsigned or ad-hoc signed app that will trigger Gatekeeper warnings, and there are several concurrency and error-handling gaps that could cause crashes or data loss in edge cases. The API contract handling is mostly correct but needs better tolerance for malformed responses and pagination edge cases.

## Findings

| Severity | Location | Issue | Why it matters | Concrete fix |
|----------|----------|-------|----------------|--------------|
| **Blocker** | Package.swift:3-4 | Package name is `Harbor` but product is `uSentry` | Confusing for users, breaks SPM conventions, leftover from fork | Rename package to `uSentry` or add a note explaining the internal codename |
| **Blocker** | build.sh:13-14 | Falls back to ad-hoc signing (`${identity:--}`) | Ad-hoc signed apps trigger Gatekeeper warnings on other Macs; users may not be able to run it | Require a valid Developer ID certificate, or document that users must right-click → Open |
| **Major** | UniFiClient.swift:88-104 | `getAll` pagination can infinite-loop if API returns inconsistent `totalCount` | If `totalCount` is nil or wrong, loop may never terminate or miss items | Add a max iteration guard (e.g., 100 pages) and validate `offset` progression |
| **Major** | UniFiStore.swift:36-58 | `load()` sets `loading = false` and `refreshed = Date()` outside `defer` | If an error is thrown, `loading` stays `true` forever, blocking UI | Use `defer { loading = false; refreshed = Date() }` |
| **Major** | UniFiSession.swift:13-18 | `restore()` silently swallows all errors with `try?` | Users get no feedback if Keychain is locked or profile is corrupted | Log errors or set `self.error` to explain why restore failed |
| **Major** | UniFiProfile.swift:58-70 | `keep()` doesn't set `kSecAttrAccessible` on update path | If item exists without accessibility, it may sync to iCloud or be accessible when locked | Always set `kSecAttrAccessibleWhenUnlockedThisDeviceOnly` in both update and add paths |
| **Major** | UniFiClient.swift:42-58 | No TLS certificate validation or self-signed cert handling | UniFi consoles often use self-signed certs; app will fail with no clear error | Add ATS exception for local networking (already in Info.plist) and document self-signed cert limitation |
| **Major** | UniFiModels.swift:4-10 | `UniFiPage` requires `data` field but API may return `null` or omit it | If API returns `{"count":0,"totalCount":0}` without `data`, decoding fails | Make `data` optional with default `[]` via custom init |
| **Major** | UniFiModels.swift:70-82 | `UniFiFirewallPolicy` requires `index` and `enabled` as non-optional | API may omit these for some policies (e.g., system-defined) | Make them optional with defaults (`index: Int?`, `enabled: Bool?`) |
| **Major** | UniFiConnectionView.swift:7-12 | Manual `Binding` creation is unnecessary and error-prone | SwiftUI `@Observable` models support direct binding via `@Bindable` | Use `@Bindable var model: UniFiConnectionModel` and bind directly |
| **Major** | UniFiSession.swift:21-36 | `connect()` calls `model.test()` then `model.save()` — two separate network calls | Race condition: connection could fail between test and save | Save first, then test, or combine into one operation |
| **Minor** | UniFiClient.swift:24-36 | No timeout or cancellation support in `get()` | Long-running requests can hang the UI | Add `Task` cancellation checks and configurable timeout |
| **Minor** | UniFiClient.swift:62-83 | `integrationBase` doesn't validate IP address format | Users can enter `https://example.com` which won't work locally | Add IP/hostname validation or warning for non-private addresses |
| **Minor** | UniFiProfile.swift:11-16 | `id` computation uses `try?` and falls back to raw address | Inconsistent IDs if address is invalid | Return a stable hash of normalized address |
| **Minor** | UniFiStore.swift:32-33 | `onlineDevices` and `enabledPolicies` are computed properties | Recalculated on every access, O(n) each time | Cache or use `lazy var` if performance matters |
| **Minor** | UniFiScreens.swift:157 | `store.policies.sorted { $0.index < $1.index }` sorts on every render | O(n log n) on every view update | Sort once in store or use `@Sorted` property wrapper |
| **Minor** | Tests/HarborTests/UniFiModelsTests.swift:6-11 | Fixture loading uses `#filePath` which is brittle | Tests break if files move or run from different directory | Use `Bundle.module` or `XCTestCase` resource loading |
| **Minor** | Tests/HarborTests/UniFiStoreTests.swift:7-9 | `page()` helper creates invalid JSON when `count` is nil | Tests may pass accidentally or fail confusingly | Always provide explicit count/total in test fixtures |
| **Nit** | Info.plist:6 | `CFBundleExecutable` is `uSentry` but binary is `Harbor` | Mismatch could cause launch failures | Ensure binary name matches or update plist |
| **Nit** | README.md:39 | Says "23 tests" but there are more | Documentation drift | Update count or remove specific number |
| **Nit** | UniFiClient.swift:11 | `UniFiClient` is `Sendable` but contains `String` key | Key is immutable, so OK, but worth documenting | Add comment explaining Sendable safety |
| **Nit** | UniFiConnection.swift:5 | `@MainActor @Observable` is redundant | `@Observable` already implies main actor for UI | Remove `@MainActor` or document why both are needed |
| **Nit** | UniFiScreens.swift:44-45 | Double `.frame(maxWidth:)` is redundant | Confusing code | Remove one or combine |

## Top 5 actions

1. **Fix package naming and build signing** — Rename `Harbor` to `uSentry` throughout, and require proper Developer ID signing in `build.sh`.
2. **Fix `UniFiStore.load()` error handling** — Use `defer` for `loading`/`refreshed`, and add pagination safety guards in `getAll`.
3. **Make model fields optional** — `UniFiPage.data`, `UniFiFirewallPolicy.index/enabled` should be optional with defaults to handle API variations.
4. **Improve Keychain security** — Always set `kSecAttrAccessibleWhenUnlockedThisDeviceOnly`, and surface restore errors to users.
5. **Add TLS/self-signed cert documentation** — UniFi consoles commonly use self-signed certs; document the limitation and add clear error messages.

## What is done well

- **API contract understanding** — The envelope structure (`offset/limit/count/totalCount/data`) is correctly modeled, and pagination logic is sound for well-behaved APIs.
- **Read-only guarantee** — Only GET requests are sent, and the code structure makes it hard to accidentally add mutations.
- **Keychain storage** — API keys are stored in Keychain with `kSecAttrAccessibleWhenUnlockedThisDeviceOnly` (on add path), never synced.
- **Input validation** — `integrationBase` properly rejects non-HTTPS, credentials in URL, and path injection.
- **Test coverage** — Good coverage of happy paths, error cases, and pagination; fixtures match real API responses.
- **SwiftUI structure** — Clean separation of models, views, and store; `@Observable` used appropriately.
- **Error messages** — User-facing errors are clear and actionable (e.g., "Enter an HTTPS address with no path").
- **Privacy** — No telemetry, no analytics, no third-party dependencies; API key never leaves the Mac except to the configured console.

---

## Verification (Jarvis, 2026-12-29)

Checked every finding against the code and the live console before acting.

**Confirmed and fixed in `28c6827`:**

| Finding | Check | Fix |
|---|---|---|
| No TLS / self-signed handling (major) | `curl` default trust to `https://192.168.1.1` → exit 000, `ssl_verify_result` 18 (self-signed). The app's URLSession would fail on every connect — effectively a blocker. | `UniFiTrustDelegate` + `UniFiTrust`: system trust → accept; otherwise SHA-256 pin per host (Keychain `local.usentry.unifi.pins`), TOFU, changed cert refused; Disconnect forgets the pin. Live test through the real client passed (0.146 s). |
| `getAll` can loop on a broken `totalCount` (major) | Real if the server ignores `offset` and reports a huge total. | Page cap (200) + offset-progress guard. |
| `UniFiPage.data` required (major) | Real: `{"count":0}` without `data` would fail to decode. | `data` optional → `[]`; 2 tests. |
| `UniFiProfile.keep` accessibility only on add (major) | Real: update path omitted `kSecAttrAccessible`. | Set in both paths. |
| `UniFiSession.restore` swallows errors (major) | Real: `try?` on Keychain read gave no feedback. | Errors surfaced to `error`. |
| Package/module still `Harbor` (blocker) | Real: leftover codename from the fork. | Package/target → `uSentry`, tests → `uSentryTests`, `build.sh` path updated. |
| Fixtures via `#filePath` brittle (minor) | Real. | `Bundle.module` + `resources: [.copy("Fixtures")]`. |

**Not defects (claim checked and rejected):**

- "`loading` stays true forever on error" — false: the `do/catch` already catches everything, so the trailing resets always ran (still switched to `defer` for clarity).
- "`CFBundleExecutable` is uSentry but binary is Harbor" — false: `build.sh` copies the built binary to `Contents/MacOS/uSentry`; readback shows the executable is `uSentry`.
- "No timeout or cancellation" — false: the live client sets 10 s / 18 s timeouts and `URLSession.data(for:)` honours Task cancellation.
- "`@Observable` implies `@MainActor`" — false; both are needed and used as in the rest of the codebase.
- "`page()` helper makes invalid JSON" — false: `count ?? 0` always produces a number.
- "README says 23 tests but there are more" — false at review time (23); now 29 + optional live check, README updated.
- "Connect has a race between test and save" — not a race: the profile is saved only after a successful test; the second call is a Keychain write, not a network call.

**Finished in the follow-up commit:**

- `@Bindable` bindings in `UniFiConnectionView`; cached `onlineDevices` / `enabledPolicies` and pre-sorted `policiesByIndex` in the store.
- A clear message when the pinned certificate is refused, plus a **Forget trusted certificate** button on the connection screen.
- README: Gatekeeper note for the ad-hoc build (right-click → Open, or `xattr -dr com.apple.quarantine`).

**Left as is (by design):**

- Ad-hoc signing: v0.1 is a local build; Developer ID + notarization is deferred until an Apple Developer account exists (plan decision). README documents the one-time right-click → Open.
- Optional `index` / `enabled` on firewall policies: not changed — the 11.1.65 schema marks `enabled`, `name` and `action` required, so the strict model matches the contract.
