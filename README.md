# uSentry

A native macOS app that lets you run your UniFi Network by talking to it: ask about the network or describe a
change in plain words, review the plan, apply it. Built for homes and small businesses that cannot manage a
UniFi system on their own.

uSentry is a fork of [mSense](https://github.com/MiaAI-Lab/mSense-opnsense-mac-app) (MIT, © Zuri Hananel) —
the same SwiftUI app, rebuilt for UniFi Network. See [NOTICE](NOTICE) and [LICENSE](LICENSE).

uSentry is an independent project. It is not affiliated with or endorsed by Ubiquiti Inc.
UniFi is a trademark of Ubiquiti Inc.

## What it does

- **Overview** — site, WAN, devices online / total, clients, networks, Wi-Fi, firewall policies and zones.
- **Devices** — list with filter; tap a device for its detail and live statistics (uptime, CPU, memory, load, uplink rates).
- **Clients** — list with filter; tap a client for its detail.
- **Networks & Wi-Fi** — names, VLANs, management, security, frequencies, enabled/disabled.
- **Firewall** — policies by index and zones; tap a policy to see its zones and origin, toggle logging, and
  enable/disable, duplicate or delete user-defined policies. **New rule** creates a policy (switched off
  first, as mSense does).
- **VPN** — VPN servers and site-to-site tunnels.
- **Search (⌘K)**, **Ask AI (⌘J)**, **New Rule (⌘N)**, sections ⌘1–⌘0; **What the AI sees** shows the exact
  context sent with a question.
- **Assistant** — ask about your network or describe a change. An OpenAI-compatible model (Ollama on this Mac or
  on your LAN, or a cloud API) proposes the change; nothing is sent to the console until you press **Apply**.

## Model settings

**Assistant → Model settings…** — pick a provider card, then an endpoint/model:

| provider | default endpoint | default model | auth |
|---|---|---|---|
| **Ollama** (this Mac) | `http://127.0.0.1:11434` | `qwen3:4b` | none |
| **Prime M5** (local network, tensorfold qwen4-35b) | `http://127.0.0.1:18092/v1` | `qwen4-35b-mlx4` | none |
| **Ollama Cloud** | `https://ollama.com/v1/chat/completions` | `gpt-oss:120b-cloud` | API key |
| **Gemini** | `https://generativelanguage.googleapis.com/v1beta/openai/chat/completions` | `gemini-2.5-flash` | API key **or OAuth** |
| **ChatGPT** | `https://api.openai.com/v1/chat/completions` | `gpt-4.1-mini` | API key **or OAuth** |
| **Claude** | `https://api.anthropic.com/v1/chat/completions` | `claude-sonnet-5-6` | API key **or OAuth** |

The Prime M5 entry assumes the tensorfold tunnel is up (`ssh -N -L 18092:127.0.0.1:8080 prime`).

### OAuth

Gemini, ChatGPT and Claude can sign in with the subscription instead of an API key:
**Sign-in → OAuth → Sign in with …** opens the provider's consent page in the browser and catches the
redirect on `http://localhost:<port>/…` (PKCE, S256). The token (and refresh token) is stored in the Keychain
(`local.usentry.unifi.ai`, account `oauth.<provider>`); a 401 triggers one refresh and a retry.

**Use existing … sign-in** imports the tokens of the CLI already signed in on this Mac:
Codex CLI (`~/.codex/auth.json`), Claude Code (login Keychain `Claude Code-credentials`), Gemini CLI
(`~/.gemini/oauth_creds.json`).

OAuth calls use what each subscription exposes: ChatGPT → `chatgpt.com/backend-api/codex/responses`
(streamed), Claude → `api.anthropic.com/v1/messages` (`anthropic-beta: oauth-2025-04-20`),
Gemini → `generativelanguage.googleapis.com/v1beta/models/<model>:generateContent`.

The context sent to the model is: site name, zones, networks, Wi-Fi names, the first 10 devices, 15 client
names and the first 25 firewall policy rows. Your API key and OAuth tokens never go to the model.

## What can be changed

Only firewall policies so far, and only what the Network API allows:

- **Logging** on/off — `PATCH loggingEnabled` (configurable policies).
- **Create** a policy — `POST /v1/sites/{siteId}/firewall/policies`.
- **Enable / disable** — `PUT` for user-defined policies only (the console refuses system-defined and derived ones).
- **Delete** — user-defined policies only.
- **Assistant proposals** — create a policy, set a policy's enabled state, set logging; every one is shown for review first.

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
swift test                  # 67 tests, plus optional live checks
./build.sh                  # uSentry.app (ad-hoc signed)
hdiutil create -volname uSentry -srcfolder uSentry.app -ov -format UDZO dist/uSentry-0.1.0.dmg
```

Optional live checks (skipped unless set):

```sh
USENTRY_LIVE_ADDRESS=https://192.168.1.1 USENTRY_LIVE_KEY=<api key> swift test --filter UniFiLiveTests
USENTRY_LIVE_AI_MODEL=qwen3:4b … # also runs the assistant against a local Ollama model
USENTRY_LIVE_OAUTH=1 USENTRY_LIVE_PRIME=1 … # OAuth adapters + Prime M5 model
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

No telemetry, no analytics, no accounts. The console API key is stored only in the local Keychain item and is
sent only to the console address you configure. AI context goes only to the model endpoint you set.

## Licence

MIT — see [LICENSE](LICENSE). Fork attribution: [NOTICE](NOTICE).
