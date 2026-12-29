# Changelog

## 0.1.0 — 28 December 2026

### Added

- **uSentry** — a fork of mSense 1.1.0 (MIT) for UniFi Network; bundle `local.usentry.unifi`, app `uSentry.app`.
- **Read-only UniFi Network Integration API client** (`X-API-Key`, HTTPS, `offset`/`limit` pagination up to 200 per page).
- **Screens:** Overview (site, WAN, devices online/total, clients, networks, Wi-Fi, firewall counts), Devices,
  Clients, Networks & Wi-Fi, Firewall policies and zones.
- **Connection screen:** console address, API key, **Test connection** (calls `v1/sites`), **Connect** — saved in the
  Keychain (`local.usentry.unifi`).
- Console address validation (`https://host[:port]`, no path).
- `./build.sh` → `uSentry.app` (ad-hoc signed) and DMG build.
- Docs: `docs/unifi-network-api-11.1.65-console.md` (console API docs) and `docs/unifi-network-api-v10.3.58-reference.md`.

### Removed

- The OPNsense modules (Policy, Migration, Firmware, VPN, Network, Assistant, Touch, Link, Status), the old app views,
  and the iPhone/iPad project.
