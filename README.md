# uSentry

A native macOS app for your UniFi Network. Read-only for now: it shows your sites, WAN, devices, clients,
networks, Wi-Fi and firewall policies, and never changes anything on the console.

uSentry is a fork of [mSense](https://github.com/MiaAI-Lab/mSense-opnsense-mac-app) (MIT, © Zuri Hananel) —
the same SwiftUI app, rebuilt for UniFi Network. See [NOTICE](NOTICE) and [LICENSE](LICENSE).

uSentry is an independent project. It is not affiliated with or endorsed by Ubiquiti Inc.
UniFi is a trademark of Ubiquiti Inc.

## What it does (v0.1)

- **Overview** — site, WAN, devices online / total, number of clients, networks, Wi-Fi broadcasts, firewall policies and zones.
- **Devices** — name, model, IP, firmware, ONLINE/OFFLINE.
- **Clients** — name, type, IP, MAC.
- **Networks & Wi-Fi** — names, VLANs, management, security, frequencies, disabled badges.
- **Firewall** — policies sorted by index (action, enabled) and zones.

Read-only: uSentry sends GET requests only.

## Requirements

- macOS 26 or later (Apple silicon)
- A UniFi console with the Network Integration API (UniFi Network 11.x)
- A **local** API key from the console: **UniFi Network → Settings → Integrations → API Keys → Create API Key**

## Connect

1. Run `uSentry.app`.
2. Enter the console address (for example `https://192.168.1.1`) and the API key.
3. Press **Test connection** — uSentry calls `v1/sites` and shows the site name.
4. Press **Connect** — the profile is saved in the Keychain (`local.usentry.unifi`) and never leaves this Mac.

UniFi consoles use a self-signed certificate. uSentry pins the console's certificate on the first connection
(trust on first use, stored in the Keychain) and refuses the connection if that certificate ever changes.
**Disconnect** forgets both the profile and the pin.

## Build

```sh
swift build -c release      # build the executable
swift test                  # 29 tests, plus an optional live check (USENTRY_LIVE_ADDRESS / USENTRY_LIVE_KEY)
./build.sh                  # uSentry.app (ad-hoc signed)
hdiutil create -volname uSentry -srcfolder uSentry.app -ov -format UDZO dist/uSentry-0.1.0.dmg
```

The local build is ad-hoc signed: on another Mac, macOS asks once on first launch — right-click the app and
choose **Open** (or run `xattr -dr com.apple.quarantine uSentry.app`). Developer ID signing and notarization
are planned once an Apple Developer account is available.

The app talks to the console at `https://<console>/proxy/network/integration`, sends `X-API-Key`, and follows
`offset`/`limit` pagination (200 per page).

## Docs

- `docs/unifi-network-api-11.1.65-console.md` — the console's own API docs (Network API 11.1.65, 79 endpoints)
- `docs/unifi-network-api-v10.3.58-reference.md` — community reference (10.3.58)

## Privacy

No telemetry, no analytics, no accounts. The API key is stored only in the local Keychain item and is sent only to
the console address you configure.

## Licence

MIT — see [LICENSE](LICENSE). Fork attribution: [NOTICE](NOTICE).
