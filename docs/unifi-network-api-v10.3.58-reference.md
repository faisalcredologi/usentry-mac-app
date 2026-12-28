# UniFi Network API — AI Agent & Developer Reference

> Comprehensive reference for the UniFi Network API v10.3.58.
> Covers all endpoints with parameters, response schemas, and ready-to-use curl examples.
> Designed for use by AI agents, automation scripts, and developers integrating with UniFi.

[![API Version](https://img.shields.io/badge/API%20Version-10.3.58-blue?style=flat-square)](https://developer.ui.com/network/v10.3.58/gettingstarted)
[![OpenAPI](https://img.shields.io/badge/OpenAPI-3.1.0-green?style=flat-square)](https://developer.ui.com)
[![Source](https://img.shields.io/badge/Source-developer.ui.com-lightgrey?style=flat-square)](https://developer.ui.com/network/v10.3.58/gettingstarted)

---

## Table of Contents

- [Authentication](#authentication)
- [Base URLs](#base-urls)
- [Request Format](#request-format)
- [Filtering](#filtering)
- [Error Handling](#error-handling)
- [Endpoint Summary](#endpoint-summary)
- [Endpoints by Category](#endpoints-by-category)
  - [Cloud Connector](#cloud-connector)
  - [Application Info](#application-info)
  - [Sites](#sites)
  - [UniFi Devices](#unifi-devices)
  - [Clients](#clients)
  - [Networks](#networks)
  - [WiFi Broadcasts](#wifi-broadcasts)
  - [Hotspot](#hotspot)
  - [Firewall](#firewall)
  - [ACL Rules](#acl-rules)
  - [Switching](#switching)
  - [DNS Policies](#dns-policies)
  - [Traffic Matching Lists](#traffic-matching-lists)
  - [Supporting Resources](#supporting-resources)

---

## Authentication

All requests require an **API Key** passed via the `X-API-Key` header.

> **How to generate:** In your UniFi application go to **Settings → Integrations → API Keys → Create API Key**

```http
X-API-Key: your-api-key-here
Accept: application/json
Content-Type: application/json
```

---

## Base URLs

The API supports two connection modes:

| Mode | Base URL | Requirements |
|------|----------|--------------|
| **Remote** (UniFi Cloud) | `https://api.ui.com/v1/connector/consoles/{consoleId}/proxy/network/integration` | Console firmware ≥ 5.0.3 |
| **Local** (Direct) | `https://<controller-ip>/integration` | LAN access to controller |

All `/v1/...` endpoint paths below are appended to the chosen base URL.

**Remote example:**
```
https://api.ui.com/v1/connector/consoles/abc123/proxy/network/integration/v1/sites
```

**Local example:**
```
https://<controller-ip>/integration/v1/sites
```

---

## Request Format

```bash
curl "https://<controller>/integration/v1/sites" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

For `POST` / `PUT` / `PATCH` requests, include `Content-Type: application/json` and a JSON body.

---

## Filtering

Many `GET` and `DELETE` endpoints accept a `filter` query parameter.

**Syntax:** `<property>.<function>(<arguments>)`

| Expression Type | Example |
|----------------|---------|
| Property | `name.eq('web-server')` |
| Compound | `and(enabled.eq(true), name.isNotNull())` |
| Negation | `not(name.like('guest*'))` |

**Available functions:**

| Function | Args | Applies To |
|----------|------|------------|
| `isNull` / `isNotNull` | 0 | All types |
| `eq` / `ne` | 1 | STRING, INTEGER, DECIMAL, TIMESTAMP, BOOLEAN, UUID |
| `gt` / `ge` / `lt` / `le` | 1 | STRING, INTEGER, DECIMAL, TIMESTAMP, UUID |
| `like` | 1 | STRING (use `*` as wildcard) |
| `in` / `notIn` | 1+ | STRING, INTEGER, DECIMAL, TIMESTAMP, UUID |
| `contains` / `containsAny` / `containsAll` / `containsExactly` | 1+ | SET types |
| `isEmpty` | 0 | SET types |

**Type formats:**

| Type | Format |
|------|--------|
| `STRING` | Wrapped in single quotes: `'hello'` |
| `INTEGER` | Plain number: `42` |
| `TIMESTAMP` | ISO 8601: `2025-01-29` or `2025-01-29T12:00:00Z` |
| `BOOLEAN` | `true` or `false` |
| `UUID` | `550e8400-e29b-41d4-a716-446655440000` |

---

## Error Handling

All error responses return a consistent JSON body:

```json
{
  "code": "RESOURCE_NOT_FOUND",
  "status": "NOT_FOUND",
  "message": "The requested resource does not exist."
}
```

| HTTP Status | Meaning |
|-------------|---------|
| `200` | Success |
| `400` | Bad Request — invalid parameters or body |
| `401` | Unauthorized — missing or invalid API key |
| `403` | Forbidden — API key lacks permission |
| `404` | Not Found — resource does not exist |
| `409` | Conflict — resource already exists |
| `500` | Internal Server Error |

---

## Endpoint Summary

> **78 endpoints** across 14 categories

| Method | Path | Summary |
|--------|------|---------|
| `POST` | `/v1/connector/consoles/{id}/*path` | Connector - POST |
| `GET` | `/v1/connector/consoles/{id}/*path` | Connector - GET |
| `PUT` | `/v1/connector/consoles/{id}/*path` | Connector - PUT |
| `DELETE` | `/v1/connector/consoles/{id}/*path` | Connector - DELETE |
| `PATCH` | `/v1/connector/consoles/{id}/*path` | Connector - PATCH |
| `GET` | `/v1/info` | Get Application Info |
| `GET` | `/v1/sites` | List Local Sites |
| `GET` | `/v1/sites/{siteId}/devices` | List Adopted Devices |
| `POST` | `/v1/pending-devices` | Adopt Devices |
| `POST` | `/v1/sites/{siteId}/devices/{deviceId}/interfaces/ports/{portIdx}/actions` | Execute Port Action |
| `POST` | `/v1/sites/{siteId}/devices/{deviceId}/actions` | Execute Adopted Device Action |
| `GET` | `/v1/sites/{siteId}/devices/{deviceId}` | Get Adopted Device Details |
| `DELETE` | `/v1/sites/{siteId}/devices/{deviceId}` | Remove (Unadopt) Device |
| `GET` | `/v1/sites/{siteId}/devices/{deviceId}/statistics/latest` | Get Latest Adopted Device Statistics |
| `GET` | `/v1/pending-devices` | List Devices Pending Adoption |
| `POST` | `/v1/sites/{siteId}/clients/{clientId}/actions` | Execute Client Action |
| `GET` | `/v1/sites/{siteId}/clients` | List Connected Clients |
| `GET` | `/v1/sites/{siteId}/clients/{clientId}` | Get Connected Client Details |
| `GET` | `/v1/sites/{siteId}/networks` | List Networks |
| `GET` | `/v1/sites/{siteId}/networks/{networkId}` | Get Network Details |
| `POST` | `/v1/sites/{siteId}/networks` | Create Network |
| `PUT` | `/v1/sites/{siteId}/networks/{networkId}` | Update Network |
| `DELETE` | `/v1/sites/{siteId}/networks/{networkId}` | Delete Network |
| `GET` | `/v1/sites/{siteId}/networks/{networkId}/references` | Get Network References |
| `GET` | `/v1/sites/{siteId}/wifi/broadcasts` | List Wifi Broadcasts |
| `GET` | `/v1/sites/{siteId}/wifi/broadcasts/{wifiBroadcastId}` | Get Wifi Broadcast Details |
| `POST` | `/v1/sites/{siteId}/wifi/broadcasts` | Create Wifi Broadcast |
| `PUT` | `/v1/sites/{siteId}/wifi/broadcasts/{wifiBroadcastId}` | Update Wifi Broadcast |
| `DELETE` | `/v1/sites/{siteId}/wifi/broadcasts/{wifiBroadcastId}` | Delete Wifi Broadcast |
| `GET` | `/v1/sites/{siteId}/hotspot/vouchers` | List Vouchers |
| `GET` | `/v1/sites/{siteId}/hotspot/vouchers/{voucherId}` | Get Voucher Details |
| `POST` | `/v1/sites/{siteId}/hotspot/vouchers` | Generate Vouchers |
| `DELETE` | `/v1/sites/{siteId}/hotspot/vouchers/{voucherId}` | Delete Voucher |
| `DELETE` | `/v1/sites/{siteId}/hotspot/vouchers` | Delete Vouchers |
| `GET` | `/v1/sites/{siteId}/firewall/zones` | List Firewall Zones |
| `GET` | `/v1/sites/{siteId}/firewall/zones/{firewallZoneId}` | Get Firewall Zone |
| `POST` | `/v1/sites/{siteId}/firewall/zones` | Create Custom Firewall Zone |
| `PUT` | `/v1/sites/{siteId}/firewall/zones/{firewallZoneId}` | Update Firewall Zone |
| `DELETE` | `/v1/sites/{siteId}/firewall/zones/{firewallZoneId}` | Delete Custom Firewall Zone |
| `GET` | `/v1/sites/{siteId}/firewall/policies` | List Firewall Policies |
| `GET` | `/v1/sites/{siteId}/firewall/policies/{firewallPolicyId}` | Get Firewall Policy |
| `POST` | `/v1/sites/{siteId}/firewall/policies` | Create Firewall Policy |
| `PUT` | `/v1/sites/{siteId}/firewall/policies/{firewallPolicyId}` | Update Firewall Policy |
| `DELETE` | `/v1/sites/{siteId}/firewall/policies/{firewallPolicyId}` | Delete Firewall Policy |
| `PATCH` | `/v1/sites/{siteId}/firewall/policies/{firewallPolicyId}` | Patch Firewall Policy |
| `GET` | `/v1/sites/{siteId}/firewall/policies/ordering` | Get User-Defined Firewall Policy Ordering |
| `PUT` | `/v1/sites/{siteId}/firewall/policies/ordering` | Reorder User-Defined Firewall Policies |
| `GET` | `/v1/sites/{siteId}/acl-rules` | List ACL Rules |
| `GET` | `/v1/sites/{siteId}/acl-rules/{aclRuleId}` | Get ACL Rule |
| `POST` | `/v1/sites/{siteId}/acl-rules` | Create ACL Rule |
| `PUT` | `/v1/sites/{siteId}/acl-rules/{aclRuleId}` | Update ACL Rule |
| `DELETE` | `/v1/sites/{siteId}/acl-rules/{aclRuleId}` | Delete ACL Rule |
| `GET` | `/v1/sites/{siteId}/acl-rules/ordering` | Get User-Defined ACL Rule Ordering |
| `PUT` | `/v1/sites/{siteId}/acl-rules/ordering` | Reorder User-Defined ACL Rules |
| `GET` | `/v1/sites/{siteId}/switching/switch-stacks` | List Switch Stacks |
| `GET` | `/v1/sites/{siteId}/switching/switch-stacks/{switchStackId}` | Get Switch Stack |
| `GET` | `/v1/sites/{siteId}/switching/mc-lag-domains` | List MC-LAG Domains |
| `GET` | `/v1/sites/{siteId}/switching/mc-lag-domains/{mcLagDomainId}` | Get MC-LAG Domain |
| `GET` | `/v1/sites/{siteId}/switching/lags` | List LAGs |
| `GET` | `/v1/sites/{siteId}/switching/lags/{lagId}` | Get LAG Details |
| `GET` | `/v1/sites/{siteId}/dns/policies` | List DNS Policies |
| `GET` | `/v1/sites/{siteId}/dns/policies/{dnsPolicyId}` | Get DNS Policy |
| `POST` | `/v1/sites/{siteId}/dns/policies` | Create DNS Policy |
| `PUT` | `/v1/sites/{siteId}/dns/policies/{dnsPolicyId}` | Update DNS Policy |
| `DELETE` | `/v1/sites/{siteId}/dns/policies/{dnsPolicyId}` | Delete DNS Policy |
| `GET` | `/v1/sites/{siteId}/traffic-matching-lists` | List Traffic Matching Lists |
| `GET` | `/v1/sites/{siteId}/traffic-matching-lists/{trafficMatchingListId}` | Get Traffic Matching List |
| `POST` | `/v1/sites/{siteId}/traffic-matching-lists` | Create Traffic Matching List |
| `PUT` | `/v1/sites/{siteId}/traffic-matching-lists/{trafficMatchingListId}` | Update Traffic Matching List |
| `DELETE` | `/v1/sites/{siteId}/traffic-matching-lists/{trafficMatchingListId}` | Delete Traffic Matching List |
| `GET` | `/v1/sites/{siteId}/wans` | List WAN Interfaces |
| `GET` | `/v1/sites/{siteId}/vpn/site-to-site-tunnels` | List Site-To-Site VPN Tunnels |
| `GET` | `/v1/sites/{siteId}/vpn/servers` | List VPN Servers |
| `GET` | `/v1/sites/{siteId}/radius/profiles` | List Radius Profiles |
| `GET` | `/v1/sites/{siteId}/device-tags` | List Device Tags |
| `GET` | `/v1/dpi/categories` | List DPI Application Categories |
| `GET` | `/v1/dpi/applications` | List DPI Applications |
| `GET` | `/v1/countries` | List Countries |

---

## Endpoints by Category

---

### Cloud Connector

The Cloud Connector proxies requests through `api.ui.com` to a remote console. Requires console firmware ≥ 5.0.3.

#### Connector - POST

![POST](https://img.shields.io/badge/POST-28a745?style=flat-square) `POST /v1/connector/consoles/{id}/*path`

Forward POST requests to UniFi applications via the cloud proxy.

**Path Parameters**

| Name | Type | Required |
|------|------|----------|
| `id` | `string` | ✅ |
| `*path` | `string` | ✅ |

```bash
curl -X POST "https://api.ui.com/v1/connector/consoles/{consoleId}/*path" \
  -H "Accept: application/json" \
  -H "Content-Type: application/json" \
  -H "X-API-Key: <your-api-key>" \
  -d '{}'
```

---

#### Connector - GET

![GET](https://img.shields.io/badge/GET-0075ca?style=flat-square) `GET /v1/connector/consoles/{id}/*path`

Forward GET requests to UniFi applications via the cloud proxy.

```bash
curl "https://api.ui.com/v1/connector/consoles/{consoleId}/*path" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

---

#### Connector - PUT

![PUT](https://img.shields.io/badge/PUT-e67e22?style=flat-square) `PUT /v1/connector/consoles/{id}/*path`

Forward PUT requests to UniFi applications via the cloud proxy.

```bash
curl -X PUT "https://api.ui.com/v1/connector/consoles/{consoleId}/*path" \
  -H "Accept: application/json" \
  -H "Content-Type: application/json" \
  -H "X-API-Key: <your-api-key>" \
  -d '{}'
```

---

#### Connector - DELETE

![DELETE](https://img.shields.io/badge/DELETE-e74c3c?style=flat-square) `DELETE /v1/connector/consoles/{id}/*path`

Forward DELETE requests to UniFi applications via the cloud proxy.

```bash
curl -X DELETE "https://api.ui.com/v1/connector/consoles/{consoleId}/*path" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

---

#### Connector - PATCH

![PATCH](https://img.shields.io/badge/PATCH-8e44ad?style=flat-square) `PATCH /v1/connector/consoles/{id}/*path`

Forward PATCH requests to UniFi applications via the cloud proxy.

```bash
curl -X PATCH "https://api.ui.com/v1/connector/consoles/{consoleId}/*path" \
  -H "Accept: application/json" \
  -H "Content-Type: application/json" \
  -H "X-API-Key: <your-api-key>" \
  -d '{}'
```

---

### Application Info

#### Get Application Info

![GET](https://img.shields.io/badge/GET-0075ca?style=flat-square) `GET /v1/info`

Returns general details about the UniFi Network application, including version and runtime metadata.

**Response Fields** (required): `applicationVersion`

```bash
curl "https://<controller>/integration/v1/info" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

---

### Sites

#### List Local Sites

![GET](https://img.shields.io/badge/GET-0075ca?style=flat-square) `GET /v1/sites`

Retrieve a paginated list of local sites managed by this Network application. Site ID is required for all other API calls.

**Query Parameters**

| Name | Type | Required | Default | Max |
|------|------|----------|---------|-----|
| `offset` | `integer` | — | 0 | — |
| `limit` | `integer` | — | 25 | 200 |
| `filter` | `string` | — | — | — |

**Response Fields** (required): `id`, `internalReference`, `name`

```bash
curl "https://<controller>/integration/v1/sites" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

---

### UniFi Devices

#### List Adopted Devices

![GET](https://img.shields.io/badge/GET-0075ca?style=flat-square) `GET /v1/sites/{siteId}/devices`

Retrieve a paginated list of adopted devices for a site.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |

**Query Parameters**

| Name | Type | Required | Default | Max |
|------|------|----------|---------|-----|
| `offset` | `integer` | — | 0 | — |
| `limit` | `integer` | — | 25 | 200 |
| `filter` | `string` | — | — | — |

**Response Fields** (required): `id`, `mac`, `model`, `name`, `state`, `type`

```bash
curl "https://<controller>/integration/v1/sites/{siteId}/devices" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

---

#### Adopt Devices

![POST](https://img.shields.io/badge/POST-28a745?style=flat-square) `POST /v1/pending-devices`

Adopt one or more pending devices by MAC address.

**Request Body Fields**

| Field | Type |
|-------|------|
| `mac` | `string` |
| `siteId` | `string` |

```bash
curl -X POST "https://<controller>/integration/v1/pending-devices" \
  -H "Accept: application/json" \
  -H "Content-Type: application/json" \
  -H "X-API-Key: <your-api-key>" \
  -d '{"mac": "aa:bb:cc:dd:ee:ff", "siteId": "<siteId>"}'
```

---

#### Execute Port Action

![POST](https://img.shields.io/badge/POST-28a745?style=flat-square) `POST /v1/sites/{siteId}/devices/{deviceId}/interfaces/ports/{portIdx}/actions`

Execute an action on a specific device port (e.g. enable/disable, reset).

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |
| `deviceId` | `string` | `uuid` | ✅ |
| `portIdx` | `integer` | — | ✅ |

```bash
curl -X POST "https://<controller>/integration/v1/sites/{siteId}/devices/{deviceId}/interfaces/ports/{portIdx}/actions" \
  -H "Accept: application/json" \
  -H "Content-Type: application/json" \
  -H "X-API-Key: <your-api-key>" \
  -d '{"action": "POWER_CYCLE"}'
```

---

#### Execute Adopted Device Action

![POST](https://img.shields.io/badge/POST-28a745?style=flat-square) `POST /v1/sites/{siteId}/devices/{deviceId}/actions`

Execute an action on an adopted device (e.g. restart, locate).

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |
| `deviceId` | `string` | `uuid` | ✅ |

```bash
curl -X POST "https://<controller>/integration/v1/sites/{siteId}/devices/{deviceId}/actions" \
  -H "Accept: application/json" \
  -H "Content-Type: application/json" \
  -H "X-API-Key: <your-api-key>" \
  -d '{"action": "RESTART"}'
```

---

#### Get Adopted Device Details

![GET](https://img.shields.io/badge/GET-0075ca?style=flat-square) `GET /v1/sites/{siteId}/devices/{deviceId}`

Retrieve full details for a specific adopted device.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |
| `deviceId` | `string` | `uuid` | ✅ |

**Response Fields** (required): `id`, `mac`, `model`, `name`, `state`, `type`

```bash
curl "https://<controller>/integration/v1/sites/{siteId}/devices/{deviceId}" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

---

#### Remove (Unadopt) Device

![DELETE](https://img.shields.io/badge/DELETE-e74c3c?style=flat-square) `DELETE /v1/sites/{siteId}/devices/{deviceId}`

Remove (unadopt) a device from a site.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |
| `deviceId` | `string` | `uuid` | ✅ |

```bash
curl -X DELETE "https://<controller>/integration/v1/sites/{siteId}/devices/{deviceId}" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

---

#### Get Latest Adopted Device Statistics

![GET](https://img.shields.io/badge/GET-0075ca?style=flat-square) `GET /v1/sites/{siteId}/devices/{deviceId}/statistics/latest`

Retrieve the most recent statistics snapshot for an adopted device.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |
| `deviceId` | `string` | `uuid` | ✅ |

```bash
curl "https://<controller>/integration/v1/sites/{siteId}/devices/{deviceId}/statistics/latest" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

---

#### List Devices Pending Adoption

![GET](https://img.shields.io/badge/GET-0075ca?style=flat-square) `GET /v1/pending-devices`

Retrieve a list of devices that are available for adoption.

**Query Parameters**

| Name | Type | Required | Default | Max |
|------|------|----------|---------|-----|
| `offset` | `integer` | — | 0 | — |
| `limit` | `integer` | — | 25 | 200 |
| `filter` | `string` | — | — | — |

```bash
curl "https://<controller>/integration/v1/pending-devices" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

---

### Clients

#### Execute Client Action

![POST](https://img.shields.io/badge/POST-28a745?style=flat-square) `POST /v1/sites/{siteId}/clients/{clientId}/actions`

Execute an action on a connected client (e.g. authorize/unauthorize guest, block/unblock).

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |
| `clientId` | `string` | `uuid` | ✅ |

```bash
curl -X POST "https://<controller>/integration/v1/sites/{siteId}/clients/{clientId}/actions" \
  -H "Accept: application/json" \
  -H "Content-Type: application/json" \
  -H "X-API-Key: <your-api-key>" \
  -d '{"action": "BLOCK"}'
```

---

#### List Connected Clients

![GET](https://img.shields.io/badge/GET-0075ca?style=flat-square) `GET /v1/sites/{siteId}/clients`

Retrieve a paginated list of currently connected clients (wired, wireless, VPN, guest).

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |

**Query Parameters**

| Name | Type | Required | Default | Max |
|------|------|----------|---------|-----|
| `offset` | `integer` | — | 0 | — |
| `limit` | `integer` | — | 25 | 200 |
| `filter` | `string` | — | — | — |

```bash
curl "https://<controller>/integration/v1/sites/{siteId}/clients" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

---

#### Get Connected Client Details

![GET](https://img.shields.io/badge/GET-0075ca?style=flat-square) `GET /v1/sites/{siteId}/clients/{clientId}`

Retrieve full details for a specific connected client.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |
| `clientId` | `string` | `uuid` | ✅ |

```bash
curl "https://<controller>/integration/v1/sites/{siteId}/clients/{clientId}" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

---

### Networks

#### List Networks

![GET](https://img.shields.io/badge/GET-0075ca?style=flat-square) `GET /v1/sites/{siteId}/networks`

Retrieve a paginated list of network configurations (VLANs, DHCP, NAT, IPv4/IPv6).

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |

**Query Parameters**

| Name | Type | Required | Default | Max |
|------|------|----------|---------|-----|
| `offset` | `integer` | — | 0 | — |
| `limit` | `integer` | — | 25 | 200 |
| `filter` | `string` | — | — | — |

```bash
curl "https://<controller>/integration/v1/sites/{siteId}/networks" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

---

#### Get Network Details

![GET](https://img.shields.io/badge/GET-0075ca?style=flat-square) `GET /v1/sites/{siteId}/networks/{networkId}`

Retrieve full configuration details for a specific network.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |
| `networkId` | `string` | `uuid` | ✅ |

```bash
curl "https://<controller>/integration/v1/sites/{siteId}/networks/{networkId}" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

---

#### Create Network

![POST](https://img.shields.io/badge/POST-28a745?style=flat-square) `POST /v1/sites/{siteId}/networks`

Create a new network configuration on a site.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |

**Request Body Fields**

| Field | Type |
|-------|------|
| `name` | `string` |
| `type` | `string` |

```bash
curl -X POST "https://<controller>/integration/v1/sites/{siteId}/networks" \
  -H "Accept: application/json" \
  -H "Content-Type: application/json" \
  -H "X-API-Key: <your-api-key>" \
  -d '{"name": "My Network", "type": "VLAN_ONLY"}'
```

---

#### Update Network

![PUT](https://img.shields.io/badge/PUT-e67e22?style=flat-square) `PUT /v1/sites/{siteId}/networks/{networkId}`

Update an existing network configuration.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |
| `networkId` | `string` | `uuid` | ✅ |

```bash
curl -X PUT "https://<controller>/integration/v1/sites/{siteId}/networks/{networkId}" \
  -H "Accept: application/json" \
  -H "Content-Type: application/json" \
  -H "X-API-Key: <your-api-key>" \
  -d '{}'
```

---

#### Delete Network

![DELETE](https://img.shields.io/badge/DELETE-e74c3c?style=flat-square) `DELETE /v1/sites/{siteId}/networks/{networkId}`

Delete a network configuration from a site.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |
| `networkId` | `string` | `uuid` | ✅ |

```bash
curl -X DELETE "https://<controller>/integration/v1/sites/{siteId}/networks/{networkId}" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

---

#### Get Network References

![GET](https://img.shields.io/badge/GET-0075ca?style=flat-square) `GET /v1/sites/{siteId}/networks/{networkId}/references`

Retrieve objects that reference a given network (e.g. firewall policies, devices using it).

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |
| `networkId` | `string` | `uuid` | ✅ |

```bash
curl "https://<controller>/integration/v1/sites/{siteId}/networks/{networkId}/references" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

---

### WiFi Broadcasts

#### List Wifi Broadcasts

![GET](https://img.shields.io/badge/GET-0075ca?style=flat-square) `GET /v1/sites/{siteId}/wifi/broadcasts`

Retrieve a paginated list of WiFi networks (SSIDs) for a site.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |

**Query Parameters**

| Name | Type | Required | Default | Max |
|------|------|----------|---------|-----|
| `offset` | `integer` | — | 0 | — |
| `limit` | `integer` | — | 25 | 200 |
| `filter` | `string` | — | — | — |

```bash
curl "https://<controller>/integration/v1/sites/{siteId}/wifi/broadcasts" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

---

#### Get Wifi Broadcast Details

![GET](https://img.shields.io/badge/GET-0075ca?style=flat-square) `GET /v1/sites/{siteId}/wifi/broadcasts/{wifiBroadcastId}`

Retrieve full details for a specific WiFi broadcast (SSID).

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |
| `wifiBroadcastId` | `string` | `uuid` | ✅ |

```bash
curl "https://<controller>/integration/v1/sites/{siteId}/wifi/broadcasts/{wifiBroadcastId}" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

---

#### Create Wifi Broadcast

![POST](https://img.shields.io/badge/POST-28a745?style=flat-square) `POST /v1/sites/{siteId}/wifi/broadcasts`

Create a new WiFi network (SSID) on a site.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |

**Request Body Fields**

| Field | Type |
|-------|------|
| `name` | `string` |
| `ssid` | `string` |
| `enabled` | `boolean` |

```bash
curl -X POST "https://<controller>/integration/v1/sites/{siteId}/wifi/broadcasts" \
  -H "Accept: application/json" \
  -H "Content-Type: application/json" \
  -H "X-API-Key: <your-api-key>" \
  -d '{"name": "My WiFi", "ssid": "MyNetwork", "enabled": true}'
```

---

#### Update Wifi Broadcast

![PUT](https://img.shields.io/badge/PUT-e67e22?style=flat-square) `PUT /v1/sites/{siteId}/wifi/broadcasts/{wifiBroadcastId}`

Update an existing WiFi broadcast configuration.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |
| `wifiBroadcastId` | `string` | `uuid` | ✅ |

```bash
curl -X PUT "https://<controller>/integration/v1/sites/{siteId}/wifi/broadcasts/{wifiBroadcastId}" \
  -H "Accept: application/json" \
  -H "Content-Type: application/json" \
  -H "X-API-Key: <your-api-key>" \
  -d '{}'
```

---

#### Delete Wifi Broadcast

![DELETE](https://img.shields.io/badge/DELETE-e74c3c?style=flat-square) `DELETE /v1/sites/{siteId}/wifi/broadcasts/{wifiBroadcastId}`

Delete a WiFi network (SSID) from a site.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |
| `wifiBroadcastId` | `string` | `uuid` | ✅ |

```bash
curl -X DELETE "https://<controller>/integration/v1/sites/{siteId}/wifi/broadcasts/{wifiBroadcastId}" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

---

### Hotspot

#### List Vouchers

![GET](https://img.shields.io/badge/GET-0075ca?style=flat-square) `GET /v1/sites/{siteId}/hotspot/vouchers`

Retrieve a paginated list of hotspot vouchers for a site.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |

**Query Parameters**

| Name | Type | Required | Default | Max |
|------|------|----------|---------|-----|
| `offset` | `integer` | — | 0 | — |
| `limit` | `integer` | — | 25 | 200 |
| `filter` | `string` | — | — | — |

```bash
curl "https://<controller>/integration/v1/sites/{siteId}/hotspot/vouchers" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

---

#### Get Voucher Details

![GET](https://img.shields.io/badge/GET-0075ca?style=flat-square) `GET /v1/sites/{siteId}/hotspot/vouchers/{voucherId}`

Retrieve details for a specific hotspot voucher.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |
| `voucherId` | `string` | `uuid` | ✅ |

```bash
curl "https://<controller>/integration/v1/sites/{siteId}/hotspot/vouchers/{voucherId}" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

---

#### Generate Vouchers

![POST](https://img.shields.io/badge/POST-28a745?style=flat-square) `POST /v1/sites/{siteId}/hotspot/vouchers`

Generate one or more hotspot access vouchers.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |

**Request Body Fields**

| Field | Type |
|-------|------|
| `count` | `integer` |
| `expiresAt` | `string` |
| `durationMinutes` | `integer` |

```bash
curl -X POST "https://<controller>/integration/v1/sites/{siteId}/hotspot/vouchers" \
  -H "Accept: application/json" \
  -H "Content-Type: application/json" \
  -H "X-API-Key: <your-api-key>" \
  -d '{"count": 5, "durationMinutes": 60}'
```

---

#### Delete Voucher

![DELETE](https://img.shields.io/badge/DELETE-e74c3c?style=flat-square) `DELETE /v1/sites/{siteId}/hotspot/vouchers/{voucherId}`

Delete a specific hotspot voucher.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |
| `voucherId` | `string` | `uuid` | ✅ |

```bash
curl -X DELETE "https://<controller>/integration/v1/sites/{siteId}/hotspot/vouchers/{voucherId}" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

---

#### Delete Vouchers

![DELETE](https://img.shields.io/badge/DELETE-e74c3c?style=flat-square) `DELETE /v1/sites/{siteId}/hotspot/vouchers`

Delete multiple hotspot vouchers. Supports `filter` to target specific vouchers.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |

**Query Parameters**

| Name | Type | Required | Default | Max |
|------|------|----------|---------|-----|
| `filter` | `string` | — | — | — |

```bash
curl -X DELETE "https://<controller>/integration/v1/sites/{siteId}/hotspot/vouchers" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

---

### Firewall

#### List Firewall Zones

![GET](https://img.shields.io/badge/GET-0075ca?style=flat-square) `GET /v1/sites/{siteId}/firewall/zones`

Retrieve all firewall zones defined for a site.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |

**Query Parameters**

| Name | Type | Required | Default | Max |
|------|------|----------|---------|-----|
| `offset` | `integer` | — | 0 | — |
| `limit` | `integer` | — | 25 | 200 |
| `filter` | `string` | — | — | — |

```bash
curl "https://<controller>/integration/v1/sites/{siteId}/firewall/zones" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

---

#### Get Firewall Zone

![GET](https://img.shields.io/badge/GET-0075ca?style=flat-square) `GET /v1/sites/{siteId}/firewall/zones/{firewallZoneId}`

Retrieve details for a specific firewall zone.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |
| `firewallZoneId` | `string` | `uuid` | ✅ |

```bash
curl "https://<controller>/integration/v1/sites/{siteId}/firewall/zones/{firewallZoneId}" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

---

#### Create Custom Firewall Zone

![POST](https://img.shields.io/badge/POST-28a745?style=flat-square) `POST /v1/sites/{siteId}/firewall/zones`

Create a new custom firewall zone on a site.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |

**Request Body Fields**

| Field | Type |
|-------|------|
| `name` | `string` |
| `networkIds` | `array` |

```bash
curl -X POST "https://<controller>/integration/v1/sites/{siteId}/firewall/zones" \
  -H "Accept: application/json" \
  -H "Content-Type: application/json" \
  -H "X-API-Key: <your-api-key>" \
  -d '{"name": "IoT Zone", "networkIds": ["<networkId>"]}'
```

---

#### Update Firewall Zone

![PUT](https://img.shields.io/badge/PUT-e67e22?style=flat-square) `PUT /v1/sites/{siteId}/firewall/zones/{firewallZoneId}`

Update an existing firewall zone configuration.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |
| `firewallZoneId` | `string` | `uuid` | ✅ |

```bash
curl -X PUT "https://<controller>/integration/v1/sites/{siteId}/firewall/zones/{firewallZoneId}" \
  -H "Accept: application/json" \
  -H "Content-Type: application/json" \
  -H "X-API-Key: <your-api-key>" \
  -d '{}'
```

---

#### Delete Custom Firewall Zone

![DELETE](https://img.shields.io/badge/DELETE-e74c3c?style=flat-square) `DELETE /v1/sites/{siteId}/firewall/zones/{firewallZoneId}`

Delete a custom firewall zone. System-defined zones cannot be deleted.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |
| `firewallZoneId` | `string` | `uuid` | ✅ |

```bash
curl -X DELETE "https://<controller>/integration/v1/sites/{siteId}/firewall/zones/{firewallZoneId}" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

---

#### List Firewall Policies

![GET](https://img.shields.io/badge/GET-0075ca?style=flat-square) `GET /v1/sites/{siteId}/firewall/policies`

Retrieve all firewall policies for a site.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |

**Query Parameters**

| Name | Type | Required | Default | Max |
|------|------|----------|---------|-----|
| `offset` | `integer` | — | 0 | — |
| `limit` | `integer` | — | 25 | 200 |
| `filter` | `string` | — | — | — |

```bash
curl "https://<controller>/integration/v1/sites/{siteId}/firewall/policies" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

---

#### Get Firewall Policy

![GET](https://img.shields.io/badge/GET-0075ca?style=flat-square) `GET /v1/sites/{siteId}/firewall/policies/{firewallPolicyId}`

Retrieve full details for a specific firewall policy, including source/destination zones, traffic filters, action, and schedule.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |
| `firewallPolicyId` | `string` | `uuid` | ✅ |

**Response Fields** (required): `action`, `destination`, `enabled`, `id`, `index`, `ipProtocolScope`, `loggingEnabled`, `metadata`, `name`, `source`

```bash
curl "https://<controller>/integration/v1/sites/{siteId}/firewall/policies/{firewallPolicyId}" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

---

#### Create Firewall Policy

![POST](https://img.shields.io/badge/POST-28a745?style=flat-square) `POST /v1/sites/{siteId}/firewall/policies`

Create a new firewall policy on a site.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |

**Request Body Fields**

| Field | Type |
|-------|------|
| `enabled` | `boolean` |
| `name` | `string` |
| `description` | `string` |
| `action` | `object` (discriminated: `ALLOW`, `BLOCK`, `REJECT`) |
| `source` | `object` (zoneId + optional trafficFilter) |
| `destination` | `object` (zoneId + optional trafficFilter) |
| `ipProtocolScope` | `object` (discriminated: `IPV4`, `IPV6`, `IPV4_AND_IPV6`) |
| `loggingEnabled` | `boolean` |
| `schedule` | `object` (optional; discriminated: `EVERY_DAY`, `EVERY_WEEK`, `ONE_TIME_ONLY`, `CUSTOM`) |

```bash
curl -X POST "https://<controller>/integration/v1/sites/{siteId}/firewall/policies" \
  -H "Accept: application/json" \
  -H "Content-Type: application/json" \
  -H "X-API-Key: <your-api-key>" \
  -d '{
    "enabled": true,
    "name": "Block IoT to LAN",
    "action": {"type": "BLOCK"},
    "source": {"zoneId": "<sourceZoneId>"},
    "destination": {"zoneId": "<destZoneId>"},
    "ipProtocolScope": {"ipVersion": "IPV4"},
    "loggingEnabled": false
  }'
```

---

#### Update Firewall Policy

![PUT](https://img.shields.io/badge/PUT-e67e22?style=flat-square) `PUT /v1/sites/{siteId}/firewall/policies/{firewallPolicyId}`

Replace the full configuration of an existing firewall policy.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |
| `firewallPolicyId` | `string` | `uuid` | ✅ |

```bash
curl -X PUT "https://<controller>/integration/v1/sites/{siteId}/firewall/policies/{firewallPolicyId}" \
  -H "Accept: application/json" \
  -H "Content-Type: application/json" \
  -H "X-API-Key: <your-api-key>" \
  -d '{}'
```

---

#### Delete Firewall Policy

![DELETE](https://img.shields.io/badge/DELETE-e74c3c?style=flat-square) `DELETE /v1/sites/{siteId}/firewall/policies/{firewallPolicyId}`

Delete a firewall policy from a site.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |
| `firewallPolicyId` | `string` | `uuid` | ✅ |

```bash
curl -X DELETE "https://<controller>/integration/v1/sites/{siteId}/firewall/policies/{firewallPolicyId}" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

---

#### Patch Firewall Policy

![PATCH](https://img.shields.io/badge/PATCH-8e44ad?style=flat-square) `PATCH /v1/sites/{siteId}/firewall/policies/{firewallPolicyId}`

Partially update a firewall policy (e.g. toggle enabled state without sending the full body).

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |
| `firewallPolicyId` | `string` | `uuid` | ✅ |

```bash
curl -X PATCH "https://<controller>/integration/v1/sites/{siteId}/firewall/policies/{firewallPolicyId}" \
  -H "Accept: application/json" \
  -H "Content-Type: application/json" \
  -H "X-API-Key: <your-api-key>" \
  -d '{"enabled": false}'
```

---

#### Get User-Defined Firewall Policy Ordering

![GET](https://img.shields.io/badge/GET-0075ca?style=flat-square) `GET /v1/sites/{siteId}/firewall/policies/ordering`

Retrieve the ordered list of user-defined firewall policy IDs.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |

```bash
curl "https://<controller>/integration/v1/sites/{siteId}/firewall/policies/ordering" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

---

#### Reorder User-Defined Firewall Policies

![PUT](https://img.shields.io/badge/PUT-e67e22?style=flat-square) `PUT /v1/sites/{siteId}/firewall/policies/ordering`

Set the evaluation order of user-defined firewall policies by submitting an ordered array of policy IDs.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |

```bash
curl -X PUT "https://<controller>/integration/v1/sites/{siteId}/firewall/policies/ordering" \
  -H "Accept: application/json" \
  -H "Content-Type: application/json" \
  -H "X-API-Key: <your-api-key>" \
  -d '{"policyIds": ["<id1>", "<id2>", "<id3>"]}'
```

---

### ACL Rules

#### List ACL Rules

![GET](https://img.shields.io/badge/GET-0075ca?style=flat-square) `GET /v1/sites/{siteId}/acl-rules`

Retrieve a paginated list of ACL rules for a site.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |

**Query Parameters**

| Name | Type | Required | Default | Max |
|------|------|----------|---------|-----|
| `offset` | `integer` | — | 0 | — |
| `limit` | `integer` | — | 25 | 200 |
| `filter` | `string` | — | — | — |

```bash
curl "https://<controller>/integration/v1/sites/{siteId}/acl-rules" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

---

#### Get ACL Rule

![GET](https://img.shields.io/badge/GET-0075ca?style=flat-square) `GET /v1/sites/{siteId}/acl-rules/{aclRuleId}`

Retrieve details for a specific ACL rule.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |
| `aclRuleId` | `string` | `uuid` | ✅ |

```bash
curl "https://<controller>/integration/v1/sites/{siteId}/acl-rules/{aclRuleId}" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

---

#### Create ACL Rule

![POST](https://img.shields.io/badge/POST-28a745?style=flat-square) `POST /v1/sites/{siteId}/acl-rules`

Create a new ACL rule on a site.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |

```bash
curl -X POST "https://<controller>/integration/v1/sites/{siteId}/acl-rules" \
  -H "Accept: application/json" \
  -H "Content-Type: application/json" \
  -H "X-API-Key: <your-api-key>" \
  -d '{}'
```

---

#### Update ACL Rule

![PUT](https://img.shields.io/badge/PUT-e67e22?style=flat-square) `PUT /v1/sites/{siteId}/acl-rules/{aclRuleId}`

Replace the full configuration of an ACL rule.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |
| `aclRuleId` | `string` | `uuid` | ✅ |

```bash
curl -X PUT "https://<controller>/integration/v1/sites/{siteId}/acl-rules/{aclRuleId}" \
  -H "Accept: application/json" \
  -H "Content-Type: application/json" \
  -H "X-API-Key: <your-api-key>" \
  -d '{}'
```

---

#### Delete ACL Rule

![DELETE](https://img.shields.io/badge/DELETE-e74c3c?style=flat-square) `DELETE /v1/sites/{siteId}/acl-rules/{aclRuleId}`

Delete an ACL rule from a site.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |
| `aclRuleId` | `string` | `uuid` | ✅ |

```bash
curl -X DELETE "https://<controller>/integration/v1/sites/{siteId}/acl-rules/{aclRuleId}" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

---

#### Get User-Defined ACL Rule Ordering

![GET](https://img.shields.io/badge/GET-0075ca?style=flat-square) `GET /v1/sites/{siteId}/acl-rules/ordering`

Retrieve the current evaluation order of user-defined ACL rules.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |

```bash
curl "https://<controller>/integration/v1/sites/{siteId}/acl-rules/ordering" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

---

#### Reorder User-Defined ACL Rules

![PUT](https://img.shields.io/badge/PUT-e67e22?style=flat-square) `PUT /v1/sites/{siteId}/acl-rules/ordering`

Set the evaluation order of ACL rules by submitting an ordered array of rule IDs.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |

```bash
curl -X PUT "https://<controller>/integration/v1/sites/{siteId}/acl-rules/ordering" \
  -H "Accept: application/json" \
  -H "Content-Type: application/json" \
  -H "X-API-Key: <your-api-key>" \
  -d '{"ruleIds": ["<id1>", "<id2>"]}'
```

---

### Switching

#### List Switch Stacks

![GET](https://img.shields.io/badge/GET-0075ca?style=flat-square) `GET /v1/sites/{siteId}/switching/switch-stacks`

Retrieve a paginated list of switch stacks for a site.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |

**Query Parameters**

| Name | Type | Required | Default | Max |
|------|------|----------|---------|-----|
| `offset` | `integer` | — | 0 | — |
| `limit` | `integer` | — | 25 | 200 |

```bash
curl "https://<controller>/integration/v1/sites/{siteId}/switching/switch-stacks" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

---

#### Get Switch Stack

![GET](https://img.shields.io/badge/GET-0075ca?style=flat-square) `GET /v1/sites/{siteId}/switching/switch-stacks/{switchStackId}`

Retrieve details for a specific switch stack.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |
| `switchStackId` | `string` | `uuid` | ✅ |

```bash
curl "https://<controller>/integration/v1/sites/{siteId}/switching/switch-stacks/{switchStackId}" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

---

#### List MC-LAG Domains

![GET](https://img.shields.io/badge/GET-0075ca?style=flat-square) `GET /v1/sites/{siteId}/switching/mc-lag-domains`

Retrieve a paginated list of MC-LAG domains for a site.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |

**Query Parameters**

| Name | Type | Required | Default | Max |
|------|------|----------|---------|-----|
| `offset` | `integer` | — | 0 | — |
| `limit` | `integer` | — | 25 | 200 |

```bash
curl "https://<controller>/integration/v1/sites/{siteId}/switching/mc-lag-domains" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

---

#### Get MC-LAG Domain

![GET](https://img.shields.io/badge/GET-0075ca?style=flat-square) `GET /v1/sites/{siteId}/switching/mc-lag-domains/{mcLagDomainId}`

Retrieve details for a specific MC-LAG domain.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |
| `mcLagDomainId` | `string` | `uuid` | ✅ |

```bash
curl "https://<controller>/integration/v1/sites/{siteId}/switching/mc-lag-domains/{mcLagDomainId}" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

---

#### List LAGs

![GET](https://img.shields.io/badge/GET-0075ca?style=flat-square) `GET /v1/sites/{siteId}/switching/lags`

Retrieve a paginated list of Link Aggregation Groups (LAGs) for a site.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |

**Query Parameters**

| Name | Type | Required | Default | Max |
|------|------|----------|---------|-----|
| `offset` | `integer` | — | 0 | — |
| `limit` | `integer` | — | 25 | 200 |

```bash
curl "https://<controller>/integration/v1/sites/{siteId}/switching/lags" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

---

#### Get LAG Details

![GET](https://img.shields.io/badge/GET-0075ca?style=flat-square) `GET /v1/sites/{siteId}/switching/lags/{lagId}`

Retrieve details for a specific Link Aggregation Group.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |
| `lagId` | `string` | `uuid` | ✅ |

```bash
curl "https://<controller>/integration/v1/sites/{siteId}/switching/lags/{lagId}" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

---

### DNS Policies

#### List DNS Policies

![GET](https://img.shields.io/badge/GET-0075ca?style=flat-square) `GET /v1/sites/{siteId}/dns/policies`

Retrieve a paginated list of DNS policies for a site.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |

**Query Parameters**

| Name | Type | Required | Default | Max |
|------|------|----------|---------|-----|
| `offset` | `integer` | — | 0 | — |
| `limit` | `integer` | — | 25 | 200 |
| `filter` | `string` | — | — | — |

```bash
curl "https://<controller>/integration/v1/sites/{siteId}/dns/policies" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

---

#### Get DNS Policy

![GET](https://img.shields.io/badge/GET-0075ca?style=flat-square) `GET /v1/sites/{siteId}/dns/policies/{dnsPolicyId}`

Retrieve details for a specific DNS policy.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |
| `dnsPolicyId` | `string` | `uuid` | ✅ |

```bash
curl "https://<controller>/integration/v1/sites/{siteId}/dns/policies/{dnsPolicyId}" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

---

#### Create DNS Policy

![POST](https://img.shields.io/badge/POST-28a745?style=flat-square) `POST /v1/sites/{siteId}/dns/policies`

Create a new DNS policy on a site.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |

```bash
curl -X POST "https://<controller>/integration/v1/sites/{siteId}/dns/policies" \
  -H "Accept: application/json" \
  -H "Content-Type: application/json" \
  -H "X-API-Key: <your-api-key>" \
  -d '{}'
```

---

#### Update DNS Policy

![PUT](https://img.shields.io/badge/PUT-e67e22?style=flat-square) `PUT /v1/sites/{siteId}/dns/policies/{dnsPolicyId}`

Replace the full configuration of an existing DNS policy.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |
| `dnsPolicyId` | `string` | `uuid` | ✅ |

```bash
curl -X PUT "https://<controller>/integration/v1/sites/{siteId}/dns/policies/{dnsPolicyId}" \
  -H "Accept: application/json" \
  -H "Content-Type: application/json" \
  -H "X-API-Key: <your-api-key>" \
  -d '{}'
```

---

#### Delete DNS Policy

![DELETE](https://img.shields.io/badge/DELETE-e74c3c?style=flat-square) `DELETE /v1/sites/{siteId}/dns/policies/{dnsPolicyId}`

Delete a DNS policy from a site.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |
| `dnsPolicyId` | `string` | `uuid` | ✅ |

```bash
curl -X DELETE "https://<controller>/integration/v1/sites/{siteId}/dns/policies/{dnsPolicyId}" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

---

### Traffic Matching Lists

#### List Traffic Matching Lists

![GET](https://img.shields.io/badge/GET-0075ca?style=flat-square) `GET /v1/sites/{siteId}/traffic-matching-lists`

Retrieve all traffic matching lists for a site (used in firewall policy traffic filters).

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |

**Query Parameters**

| Name | Type | Required | Default | Max |
|------|------|----------|---------|-----|
| `offset` | `integer` | — | 0 | — |
| `limit` | `integer` | — | 25 | 200 |
| `filter` | `string` | — | — | — |

```bash
curl "https://<controller>/integration/v1/sites/{siteId}/traffic-matching-lists" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

---

#### Get Traffic Matching List

![GET](https://img.shields.io/badge/GET-0075ca?style=flat-square) `GET /v1/sites/{siteId}/traffic-matching-lists/{trafficMatchingListId}`

Retrieve details for a specific traffic matching list.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |
| `trafficMatchingListId` | `string` | `uuid` | ✅ |

```bash
curl "https://<controller>/integration/v1/sites/{siteId}/traffic-matching-lists/{trafficMatchingListId}" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

---

#### Create Traffic Matching List

![POST](https://img.shields.io/badge/POST-28a745?style=flat-square) `POST /v1/sites/{siteId}/traffic-matching-lists`

Create a new traffic matching list on a site.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |

```bash
curl -X POST "https://<controller>/integration/v1/sites/{siteId}/traffic-matching-lists" \
  -H "Accept: application/json" \
  -H "Content-Type: application/json" \
  -H "X-API-Key: <your-api-key>" \
  -d '{}'
```

---

#### Update Traffic Matching List

![PUT](https://img.shields.io/badge/PUT-e67e22?style=flat-square) `PUT /v1/sites/{siteId}/traffic-matching-lists/{trafficMatchingListId}`

Replace the full configuration of a traffic matching list.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |
| `trafficMatchingListId` | `string` | `uuid` | ✅ |

```bash
curl -X PUT "https://<controller>/integration/v1/sites/{siteId}/traffic-matching-lists/{trafficMatchingListId}" \
  -H "Accept: application/json" \
  -H "Content-Type: application/json" \
  -H "X-API-Key: <your-api-key>" \
  -d '{}'
```

---

#### Delete Traffic Matching List

![DELETE](https://img.shields.io/badge/DELETE-e74c3c?style=flat-square) `DELETE /v1/sites/{siteId}/traffic-matching-lists/{trafficMatchingListId}`

Delete a traffic matching list from a site.

**Path Parameters**

| Name | Type | Format | Required |
|------|------|--------|----------|
| `siteId` | `string` | `uuid` | ✅ |
| `trafficMatchingListId` | `string` | `uuid` | ✅ |

```bash
curl -X DELETE "https://<controller>/integration/v1/sites/{siteId}/traffic-matching-lists/{trafficMatchingListId}" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

---

### Supporting Resources

Read-only endpoints for lookups used in firewall policies, ACL rules, and DNS configuration.

#### List WAN Interfaces

![GET](https://img.shields.io/badge/GET-0075ca?style=flat-square) `GET /v1/sites/{siteId}/wans`

**Path Parameters:** `siteId` (uuid, required)

```bash
curl "https://<controller>/integration/v1/sites/{siteId}/wans" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

#### List Site-to-Site VPN Tunnels

![GET](https://img.shields.io/badge/GET-0075ca?style=flat-square) `GET /v1/sites/{siteId}/vpn/site-to-site-tunnels`

**Path Parameters:** `siteId` (uuid, required)

```bash
curl "https://<controller>/integration/v1/sites/{siteId}/vpn/site-to-site-tunnels" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

#### List VPN Servers

![GET](https://img.shields.io/badge/GET-0075ca?style=flat-square) `GET /v1/sites/{siteId}/vpn/servers`

**Path Parameters:** `siteId` (uuid, required)

```bash
curl "https://<controller>/integration/v1/sites/{siteId}/vpn/servers" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

#### List RADIUS Profiles

![GET](https://img.shields.io/badge/GET-0075ca?style=flat-square) `GET /v1/sites/{siteId}/radius/profiles`

**Path Parameters:** `siteId` (uuid, required)

```bash
curl "https://<controller>/integration/v1/sites/{siteId}/radius/profiles" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

#### List Device Tags

![GET](https://img.shields.io/badge/GET-0075ca?style=flat-square) `GET /v1/sites/{siteId}/device-tags`

**Path Parameters:** `siteId` (uuid, required)

```bash
curl "https://<controller>/integration/v1/sites/{siteId}/device-tags" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

#### List DPI Application Categories

![GET](https://img.shields.io/badge/GET-0075ca?style=flat-square) `GET /v1/dpi/categories`

Returns predefined DPI application categories used in firewall traffic filters.

**Query Parameters:** `offset` (default: 0), `limit` (default: 25, max: 200), `filter`

```bash
curl "https://<controller>/integration/v1/dpi/categories" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

#### List DPI Applications

![GET](https://img.shields.io/badge/GET-0075ca?style=flat-square) `GET /v1/dpi/applications`

Returns DPI-recognized applications grouped by category. Use IDs in firewall policy `APPLICATION` traffic filters.

**Query Parameters:** `offset` (default: 0), `limit` (default: 25, max: 200), `filter`

```bash
curl "https://<controller>/integration/v1/dpi/applications" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

#### List Countries

![GET](https://img.shields.io/badge/GET-0075ca?style=flat-square) `GET /v1/countries`

Returns ISO country codes and names. Use IDs in firewall policy `REGION` traffic filters.

**Query Parameters:** `offset` (default: 0), `limit` (default: 25, max: 200), `filter`

**Response Fields** (required): `code`, `name`

```bash
curl "https://<controller>/integration/v1/countries" \
  -H "Accept: application/json" \
  -H "X-API-Key: <your-api-key>"
```

---

## License

This reference document is compiled from the public [UniFi Developer Portal](https://developer.ui.com).
API design and specification are owned by [Ubiquiti Inc.](https://ui.com)

---

*Generated from UniFi Network API v10.3.58 — [developer.ui.com](https://developer.ui.com/network/v10.3.58/gettingstarted)*
