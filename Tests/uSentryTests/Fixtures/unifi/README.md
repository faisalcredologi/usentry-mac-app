# UniFi API fixtures (sanitised)

Captured from the local UniFi Network Integration API on the UDM Pro
(`https://192.168.1.1/proxy/network/integration/v1/...`) on 2026-12-29.

| file | endpoint | count |
|---|---|---:|
| `sites.json` | `/v1/sites` | 1 |
| `wans.json` | `/v1/sites/{siteId}/wans` | 2 |
| `devices.json` | `/v1/sites/{siteId}/devices` | 16 |
| `clients.json` | `/v1/sites/{siteId}/clients` | 25 |
| `networks.json` | `/v1/sites/{siteId}/networks` | 2 |
| `wifi_broadcasts.json` | `/v1/sites/{siteId}/wifi/broadcasts` | 5 |
| `firewall_policies.json` | `/v1/sites/{siteId}/firewall/policies` | 25 |
| `firewall_zones.json` | `/v1/sites/{siteId}/firewall/zones` | 6 |

**Sanitised:** every `name`, `macAddress` and `ipAddress` was replaced with a
placeholder (MACs → `02:00:00:00:00:NN`, IPs → `198.51.100.N`, names → `item-N` /
`device-N` / `policy-N` / `zone-N` / `network-N`). IDs, enum values and structure
are unchanged so decoders are tested against the real field shapes.
