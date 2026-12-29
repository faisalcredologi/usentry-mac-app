# UniFi Network API — console docs (v11.1.65)

Pulled from the console's own API page (unifi.ui.com → Greenbrier UDM PRO → unifi-api/network) on 2026-12-28 via the logged-in session.
Supersedes docs/unifi-network-api-v10.3.58-reference.md (community reference, 78 endpoints).

```text
Greenbrier UDM PRO
Getting Started
Filtering
Error Handling
Application Info
Sites
UniFi Devices
Clients
Networks
WiFi Broadcasts
Hotspot
Hotspot Webhooks & External Authorization
Firewall
Access Control (ACL Rules)
Switching
DNS Policies
Traffic Matching Lists
Supporting Resources
UniFi Network API (11.1.65)
Getting Started

Provides an overview of the UniFi Network API, including authentication using API keys and request format. Start here to understand how to connect and make your first request.

Introduction

Each UniFi Application has its own API endpoints running locally on each site, offering detailed analytics and control related to that specific application. For a single endpoint with high-level insights across all your UniFi sites, refer to the UniFi Site Manager API.

Authentication and Request Format

An API Key is a unique identifier used to authenticate API requests. To generate API Keys and view an example of the API Request Format, visit the Integrations section of your UniFi application.

Filtering

Explains how to use the filter query parameter for advanced querying across list endpoints, including supported property types, syntax, and operators.

Some GET and DELETE endpoints support filtering using the filter query parameter. Each endpoint supporting filtering will have a detailed list of filterable properties, their types, and allowed functions.

Filtering Syntax

Filtering follows a structured, URL-safe syntax with three types of expressions.

1. Property Expressions

Apply functions to an individual property using the form <property>.<function>(<arguments>), where argument values are separated by commas.

Examples:

id.eq(123) checks if id is equal to 123;
name.isNotNull() checks if name is not null;
createdAt.in(2025-01-01, 2025-01-05) checks if createdAt is either 2025-01-01 or 2025-01-05.
2. Compound Expressions

Combine two or more expressions with logical operators using the form <logical-operator>(<expressions>), where expressions are separated by commas.

Examples:

and(name.isNull(), createdAt.gt(2025-01-01)) checks if name is null and createdAt is greater than 2025-01-01;
or(name.isNull(), expired.isNull(), expiresAt.isNull()) check is any of name, expired, or expiresAt is null.
3. Negation Expressions

Negate any other expressions using the the form not(<expression>).

Example:

not(name.like('guest*')) matches all values except those that start with guest.
Filterable Property Types

The table below lists all supported property types.

Type	Examples	Syntax
STRING	'Hello, ''World''!'	Must be wrapped in single quotes. To escape a single quote, use another single quote.
INTEGER	123	Must start with a digit.
DECIMAL	123, 123.321	Must start with a digit. Can include a decimal point (.).
TIMESTAMP	2025-01-29, 2025-01-29T12:39:11Z	Must follow ISO 8601 format (date or date-time).
BOOLEAN	true, false	Can be true or false.
UUID	550e8400-e29b-41d4-a716-446655440000	Must be a valid UUID format (8-4-4-4-12).
SET(STRING|INTEGER|DECIMAL|TIMESTAMP|UUID)	[1, 2, 3, 4, 5]	A set of (unique) values.
Filtering Functions

The table below lists available filtering functions, their arguments, and applicable property types:

Function	Arguments	Semantics	Supported property types
isNull	0	is null	all types
isNotNull	0	is not null	all types
eq	1	equals	STRING, INTEGER, DECIMAL, TIMESTAMP, BOOLEAN, UUID
ne	1	not equals	STRING, INTEGER, DECIMAL, TIMESTAMP, BOOLEAN, UUID
gt	1	greater than	STRING, INTEGER, DECIMAL, TIMESTAMP, UUID
ge	1	greater than or equals	STRING, INTEGER, DECIMAL, TIMESTAMP, UUID
lt	1	less than	STRING, INTEGER, DECIMAL, TIMESTAMP, UUID
le	1	less than or equals	STRING, INTEGER, DECIMAL, TIMESTAMP, UUID
like	1	matches pattern	STRING
in	1 or more	one of	STRING, INTEGER, DECIMAL, TIMESTAMP, UUID
notIn	1 or more	not one of	STRING, INTEGER, DECIMAL, TIMESTAMP, UUID
isEmpty	0	is empty	SET
contains	1	contains	SET
containsAny	1 or more	contains any of	SET
containsAll	1 or more	contains all of	SET
containsExactly	1 or more	contains exactly	SET
Pattern Matching (like Function)

The like function allows matching string properties using simple patterns:

. matches any single character. Example: type.like('type.') matches type1, but not type100;
* matches any number of characters. Example: name.like('guest*') matches guest1 and guest100;
\ is used to escape . and *.
Error Handling

Describes the standard API error response structure, including error codes, status names, and troubleshooting guidance.

Error Message
statusCode	
integer <int32>

statusName	
string

code	
string

message	
string

timestamp	
string <date-time>

requestPath	
string

requestId	
string <uuid>

In case of Internal Server Error (core = 500), request ID can be used to track down the error in the server log

Copy
{
"statusCode": 400,
"statusName": "UNAUTHORIZED",
"code": "api.authentication.missing-credentials",
"message": "Missing credentials",
"timestamp": "2024-11-27T08:13:46.966Z",
"requestPath": "/integration/v1/sites/123",
"requestId": "3fa85f64-5717-4562-b3fc-2c963f66afa6"
}
Application Info

Returns general details about the UniFi Network application, including version and runtime metadata. Useful for integration validation.

Get Application Info

Retrieve general information about the UniFi Network application.

Responses
200

OK

GET
/v1/info
Response samples
200
Copy
{
"applicationVersion": "9.1.0"
}
Sites

Endpoints for listing and managing UniFi sites within a local Network application. Site ID is required for most other API requests.

List Local Sites

Retrieve a paginated list of local sites managed by this Network application. Site ID is required for other UniFi Network API calls.

Filterable properties (click to expand)
QUERY PARAMETERS
offset	
integer <int32> >= 0
Default: 0

limit	
integer <int32> [ 0 .. 200 ]
Default: 25

filter	
string
Responses
200

OK

GET
/v1/sites
Response samples
200
Copy
Expand allCollapse all
{
"offset": 0,
"limit": 25,
"count": 10,
"totalCount": 1000,
"data": 
[
{}
]
}
UniFi Devices

Endpoints to list, inspect, and interact with UniFi devices, including adopted and pending devices. Provides device stats, port control, and actions.

List Adopted Devices

Retrieve a paginated list of all adopted devices on a site, including basic device information.

Filterable properties (click to expand)
PATH PARAMETERS
siteId
required
	
string <uuid>
QUERY PARAMETERS
offset	
integer <int32> >= 0
Default: 0

limit	
integer <int32> [ 0 .. 200 ]
Default: 25

filter	
string
Responses
200

OK

GET
/v1/sites/{siteId}/devices
Response samples
200
Copy
Expand allCollapse all
{
"offset": 0,
"limit": 25,
"count": 10,
"totalCount": 1000,
"data": 
[
{}
]
}
Adopt Devices

Adopt a device to a site.

PATH PARAMETERS
siteId
required
	
string <uuid>
REQUEST BODY SCHEMA: application/json
required
macAddress
required
	
string

ignoreDeviceLimit
required
	
boolean
Responses
200

OK

POST
/v1/sites/{siteId}/devices
Request samples
Payload
Copy
{
"macAddress": "string",
"ignoreDeviceLimit": true
}
Response samples
200
Copy
Expand allCollapse all
{
"id": "497f6eca-6276-4993-bfeb-53cbbbba6f08",
"macAddress": "94:2a:6f:26:c6:ca",
"ipAddress": "192.168.1.55",
"name": "IW HD",
"model": "UHDIW",
"supported": true,
"state": "ONLINE",
"firmwareVersion": "6.6.55",
"firmwareUpdatable": true,
"adoptedAt": "2019-08-24T14:15:22Z",
"provisionedAt": "2019-08-24T14:15:22Z",
"configurationId": "7596498d2f367dc2",
"uplink": 
{
"deviceId": "4de4adb9-21ee-47e3-aeb4-8cf8ed6c109a"
},
"features": 
{
"switching": 
{},
"accessPoint": null
},
"interfaces": 
{
"ports": 
[],
"radios": 
[]
}
}
Execute Port Action

Perform an action on a specific device port. The request body must include the action name and any applicable input arguments.

PATH PARAMETERS
portIdx
required
	
integer <int32>

siteId
required
	
string <uuid>

deviceId
required
	
string <uuid>
REQUEST BODY SCHEMA: application/json
required
action
required
	
string
POWER_CYCLE
POWER_CYCLE
Responses
200

OK

POST
/v1/sites/{siteId}/devices/{deviceId}/interfaces/ports/{portIdx}/actions
Request samples
Payload
Copy
{
"action": "POWER_CYCLE"
}
Execute Adopted Device Action

Perform an action on an specific adopted device. The request body must include the action name and any applicable input arguments.

PATH PARAMETERS
siteId
required
	
string <uuid>

deviceId
required
	
string <uuid>
REQUEST BODY SCHEMA: application/json
required
action
required
	
string
RESTART
RESTART
Responses
200

OK

POST
/v1/sites/{siteId}/devices/{deviceId}/actions
Request samples
Payload
Copy
{
"action": "RESTART"
}
Get Adopted Device Details

Retrieve detailed information about a specific adopted device, including firmware versioning, uplink state, details about device features and interfaces (ports, radios) and other key attributes.

PATH PARAMETERS
siteId
required
	
string <uuid>

deviceId
required
	
string <uuid>
Responses
200

OK

GET
/v1/sites/{siteId}/devices/{deviceId}
Response samples
200
Copy
Expand allCollapse all
{
"id": "497f6eca-6276-4993-bfeb-53cbbbba6f08",
"macAddress": "94:2a:6f:26:c6:ca",
"ipAddress": "192.168.1.55",
"name": "IW HD",
"model": "UHDIW",
"supported": true,
"state": "ONLINE",
"firmwareVersion": "6.6.55",
"firmwareUpdatable": true,
"adoptedAt": "2019-08-24T14:15:22Z",
"provisionedAt": "2019-08-24T14:15:22Z",
"configurationId": "7596498d2f367dc2",
"uplink": 
{
"deviceId": "4de4adb9-21ee-47e3-aeb4-8cf8ed6c109a"
},
"features": 
{
"switching": 
{},
"accessPoint": null
},
"interfaces": 
{
"ports": 
[],
"radios": 
[]
}
}
Remove (Unadopt) Device

Removes (unadopts) an adopted device from the site. If the device is online, it will be reset to factory defaults.

PATH PARAMETERS
siteId
required
	
string <uuid>

deviceId
required
	
string <uuid>
Responses
200

OK

DELETE
/v1/sites/{siteId}/devices/{deviceId}
Get Latest Adopted Device Statistics

Retrieve the latest real-time statistics of a specific adopted device, such as uptime, data transmission rates, CPU and memory utilization.

PATH PARAMETERS
siteId
required
	
string <uuid>

deviceId
required
	
string <uuid>
Responses
200

OK

GET
/v1/sites/{siteId}/devices/{deviceId}/statistics/latest
Response samples
200
Copy
Expand allCollapse all
{
"uptimeSec": 0,
"lastHeartbeatAt": "2019-08-24T14:15:22Z",
"nextHeartbeatAt": "2019-08-24T14:15:22Z",
"loadAverage1Min": 0.1,
"loadAverage5Min": 0.1,
"loadAverage15Min": 0.1,
"cpuUtilizationPct": 0.1,
"memoryUtilizationPct": 0.1,
"uplink": 
{
"txRateBps": 0,
"rxRateBps": 0
},
"interfaces": 
{
"radios": 
[]
}
}
List Devices Pending Adoption

Retrieve a paginated list of devices pending adoption, including basic device information.

Filterable properties (click to expand)
QUERY PARAMETERS
offset	
integer <int32> >= 0
Default: 0

limit	
integer <int32> [ 0 .. 200 ]
Default: 25

filter	
string
Responses
200

OK

GET
/v1/pending-devices
Response samples
200
Copy
Expand allCollapse all
{
"offset": 0,
"limit": 25,
"count": 10,
"totalCount": 1000,
"data": 
[
{}
]
}
Clients

Endpoints for viewing and managing connected clients (wired, wireless, VPN, and guest). Supports actions such as authorizing or unauthorizing guest access.

Execute Client Action

Perform an action on a specific connected client. The request body must include the action name and any applicable input arguments.

PATH PARAMETERS
clientId
required
	
string <uuid>

siteId
required
	
string <uuid>
REQUEST BODY SCHEMA: application/json
required
action
required
	
string
AUTHORIZE_GUEST_ACCESS
UNAUTHORIZE_GUEST_ACCESS
AUTHORIZE_GUEST_ACCESS

timeLimitMinutes	
integer <int64> [ 1 .. 1000000 ]

(Optional) how long (in minutes) the guest will be authorized to access the network. If not specified, the default limit is used from the site settings


dataUsageLimitMBytes	
integer <int64> [ 1 .. 1048576 ]

(Optional) data usage limit in megabytes


rxRateLimitKbps	
integer <int64> [ 2 .. 100000 ]

(Optional) download rate limit in kilobits per second


txRateLimitKbps	
integer <int64> [ 2 .. 100000 ]

(Optional) upload rate limit in kilobits per second

Responses
200

OK

POST
/v1/sites/{siteId}/clients/{clientId}/actions
Request samples
Payload
Example
AUTHORIZE_GUEST_ACCESS
UNAUTHORIZE_GUEST_ACCESS
AUTHORIZE_GUEST_ACCESS
Copy
{
"action": "AUTHORIZE_GUEST_ACCESS",
"timeLimitMinutes": 1,
"dataUsageLimitMBytes": 1,
"rxRateLimitKbps": 2,
"txRateLimitKbps": 2
}
Response samples
200
Example
AUTHORIZE_GUEST_ACCESS
UNAUTHORIZE_GUEST_ACCESS
AUTHORIZE_GUEST_ACCESS
Copy
Expand allCollapse all
{
"action": "AUTHORIZE_GUEST_ACCESS",
"revokedAuthorization": 
{
"authorizedAt": "2019-08-24T14:15:22Z",
"authorizationMethod": "VOUCHER",
"expiresAt": "2019-08-24T14:15:22Z",
"voucherId": "6cb0661e-2e4e-4995-b716-8eb270216a9e",
"dataUsageLimitMBytes": 1024,
"rxRateLimitKbps": 1000,
"txRateLimitKbps": 1000,
"usage": 
{}
},
"grantedAuthorization": 
{
"authorizedAt": "2019-08-24T14:15:22Z",
"authorizationMethod": "VOUCHER",
"expiresAt": "2019-08-24T14:15:22Z",
"voucherId": "6cb0661e-2e4e-4995-b716-8eb270216a9e",
"dataUsageLimitMBytes": 1024,
"rxRateLimitKbps": 1000,
"txRateLimitKbps": 1000,
"usage": 
{}
}
}
List Connected Clients

Retrieve a paginated list of all connected clients on a site, including physical devices (computers, smartphones) and active VPN connections.

Filterable properties (click to expand)
PATH PARAMETERS
siteId
required
	
string <uuid>
QUERY PARAMETERS
offset	
integer <int32> >= 0
Default: 0

limit	
integer <int32> [ 0 .. 200 ]
Default: 25

filter	
string
Responses
200

OK

GET
/v1/sites/{siteId}/clients
Response samples
200
Copy
Expand allCollapse all
{
"offset": 0,
"limit": 25,
"count": 10,
"totalCount": 1000,
"data": 
[
{}
]
}
Get Connected Client Details

Retrieve detailed information about a specific connected client, including name, IP address, MAC address, connection type and access information.

PATH PARAMETERS
clientId
required
	
string <uuid>

siteId
required
	
string <uuid>
Responses
200

OK

GET
/v1/sites/{siteId}/clients/{clientId}
Response samples
200
Example
WIRED
WIRELESS
VPN
TELEPORT
WIRED
Copy
Expand allCollapse all
{
"type": "WIRED",
"id": "497f6eca-6276-4993-bfeb-53cbbbba6f08",
"name": "string",
"connectedAt": "2019-08-24T14:15:22Z",
"ipAddress": "string",
"access": 
{
"type": "string"
},
"macAddress": "string",
"uplinkDeviceId": "c2692e57-1e51-4519-bb90-c2bdad5882ca"
}
Networks

Endpoints for creating, updating, deleting, and inspecting network configurations including VLANs, DHCP, NAT, and IPv4/IPv6 settings.

Get Network Details

Retrieve detailed information about a specific network.

PATH PARAMETERS
networkId
required
	
string <uuid>

siteId
required
	
string <uuid>
Responses
200

OK

GET
/v1/sites/{siteId}/networks/{networkId}
Response samples
200
Example
UNMANAGED
GATEWAY
SWITCH
UNMANAGED
Copy
Expand allCollapse all
{
"management": "UNMANAGED",
"id": "497f6eca-6276-4993-bfeb-53cbbbba6f08",
"name": "Default Network",
"enabled": true,
"vlanId": 1,
"metadata": 
{
"origin": "string"
},
"dhcpGuarding": 
{
"trustedDhcpServerIpAddresses": 
[]
},
"default": true
}
Update Network

Update an existing network on a site.

PATH PARAMETERS
networkId
required
	
string <uuid>

siteId
required
	
string <uuid>
REQUEST BODY SCHEMA: application/json
required
management
required
	
string
UNMANAGED
GATEWAY
SWITCH
UNMANAGED

name
required
	
string

enabled
required
	
boolean

vlanId
required
	
integer <int32> [ 1 .. 4009 ]

VLAN ID. Must be 1 for the default network and >= 2 for additional networks.


dhcpGuarding	
object (Network DHCP Guarding)

DHCP Guarding settings for this Network. If this field is omitted or null, the feature is disabled

Responses
200

OK

PUT
/v1/sites/{siteId}/networks/{networkId}
Request samples
Payload
Example
UNMANAGED
GATEWAY
SWITCH
UNMANAGED
Copy
Expand allCollapse all
{
"management": "UNMANAGED",
"name": "Default Network",
"enabled": true,
"vlanId": 1,
"dhcpGuarding": 
{
"trustedDhcpServerIpAddresses": 
[]
}
}
Response samples
200
Example
UNMANAGED
GATEWAY
SWITCH
UNMANAGED
Copy
Expand allCollapse all
{
"management": "UNMANAGED",
"id": "497f6eca-6276-4993-bfeb-53cbbbba6f08",
"name": "Default Network",
"enabled": true,
"vlanId": 1,
"metadata": 
{
"origin": "string"
},
"dhcpGuarding": 
{
"trustedDhcpServerIpAddresses": 
[]
},
"default": true
}
Delete Network

Delete an existing network on a site.

PATH PARAMETERS
networkId
required
	
string <uuid>

siteId
required
	
string <uuid>
QUERY PARAMETERS
force	
boolean
Default: false
Responses
200

OK

DELETE
/v1/sites/{siteId}/networks/{networkId}
List Networks

Retrieve a paginated list of all Networks on a site.

Filterable properties (click to expand)
PATH PARAMETERS
siteId
required
	
string <uuid>
QUERY PARAMETERS
offset	
integer <int32> >= 0
Default: 0

limit	
integer <int32> [ 0 .. 200 ]
Default: 25

filter	
string
Responses
200

OK

GET
/v1/sites/{siteId}/networks
Response samples
200
Copy
Expand allCollapse all
{
"offset": 0,
"limit": 25,
"count": 10,
"totalCount": 1000,
"data": 
[
{}
]
}
Create Network

Create a new network on a site.

PATH PARAMETERS
siteId
required
	
string <uuid>
REQUEST BODY SCHEMA: application/json
required
management
required
	
string
UNMANAGED
GATEWAY
SWITCH
UNMANAGED

name
required
	
string

enabled
required
	
boolean

vlanId
required
	
integer <int32> [ 1 .. 4009 ]

VLAN ID. Must be 1 for the default network and >= 2 for additional networks.


dhcpGuarding	
object (Network DHCP Guarding)

DHCP Guarding settings for this Network. If this field is omitted or null, the feature is disabled

Responses
201

Created

POST
/v1/sites/{siteId}/networks
Request samples
Payload
Example
UNMANAGED
GATEWAY
SWITCH
UNMANAGED
Copy
Expand allCollapse all
{
"management": "UNMANAGED",
"name": "Default Network",
"enabled": true,
"vlanId": 1,
"dhcpGuarding": 
{
"trustedDhcpServerIpAddresses": 
[]
}
}
Response samples
201
Example
UNMANAGED
GATEWAY
SWITCH
UNMANAGED
Copy
Expand allCollapse all
{
"management": "UNMANAGED",
"id": "497f6eca-6276-4993-bfeb-53cbbbba6f08",
"name": "Default Network",
"enabled": true,
"vlanId": 1,
"metadata": 
{
"origin": "string"
},
"dhcpGuarding": 
{
"trustedDhcpServerIpAddresses": 
[]
},
"default": true
}
Get Network References

Retrieve references to a specific network.

PATH PARAMETERS
networkId
required
	
string <uuid>

siteId
required
	
string <uuid>
Responses
200

OK

GET
/v1/sites/{siteId}/networks/{networkId}/references
Response samples
200
Copy
Expand allCollapse all
{
"referenceResources": 
[
{}
]
}
WiFi Broadcasts

Endpoints to create, update, or remove WiFi networks (SSIDs). Supports configuration of security, band steering, multicast filtering, and captive portals.

Get Wifi Broadcast Details

Retrieve detailed information about a specific Wifi.

PATH PARAMETERS
wifiBroadcastId
required
	
string <uuid>

siteId
required
	
string <uuid>
Responses
200

OK

GET
/v1/sites/{siteId}/wifi/broadcasts/{wifiBroadcastId}
Response samples
200
Example
STANDARD
IOT_OPTIMIZED
STANDARD
Copy
Expand allCollapse all
{
"type": "STANDARD",
"id": "497f6eca-6276-4993-bfeb-53cbbbba6f08",
"name": "string",
"metadata": 
{
"origin": "string"
},
"enabled": true,
"network": 
{
"type": "string"
},
"securityConfiguration": 
{
"type": "string",
"radiusConfiguration": null
},
"broadcastingDeviceFilter": 
{
"type": "string"
},
"mdnsProxyConfiguration": 
{
"mode": "string"
},
"multicastFilteringPolicy": 
{
"action": "string"
},
"multicastToUnicastConversionEnabled": true,
"clientIsolationEnabled": true,
"hideName": true,
"uapsdEnabled": true,
"channel2gLockedTo6": true,
"dtimPeriod2gLockedTo3": true,
"basicDataRateKbpsByFrequencyGHz": 
{
"5": 6000,
"2.4": 2000
},
"clientFilteringPolicy": 
{
"action": "ALLOW",
"macAddressFilter": 
[]
},
"blackoutScheduleConfiguration": 
{
"days": 
[]
},
"broadcastingFrequenciesGHz": 
[
2.4,
5
],
"hotspotConfiguration": 
{
"type": "string"
},
"mloEnabled": true,
"bandSteeringEnabled": true,
"arpProxyEnabled": true,
"bssTransitionEnabled": true,
"advertiseDeviceName": true,
"dtimPeriodByFrequencyGHzOverride": 
{
"5": 1,
"6": 1,
"2.4": 1
},
"dnsAssistanceConfiguration": 
{
"mode": "string"
},
"handoffSuggestionsConfiguration": 
{
"band5GHzRssiThreshold": -80,
"band6GHzRssiThreshold": -90
}
}
Update Wifi Broadcast

Update an existing Wifi Broadcast on the specified site.

PATH PARAMETERS
wifiBroadcastId
required
	
string <uuid>

siteId
required
	
string <uuid>
REQUEST BODY SCHEMA: application/json
required
type
required
	
string
STANDARD
IOT_OPTIMIZED
STANDARD

name
required
	
string

network	
object (Wifi network reference)

enabled
required
	
boolean

securityConfiguration
required
	
object (Wifi security configuration detailObject)

broadcastingDeviceFilter	
object (Broadcasting device filter)

Defines the custom scope of devices that will broadcast this WiFi network. If null, the WiFi network will be broadcast by all Access Point capable devices.


mdnsProxyConfiguration	
object (mDNS filtering configuration)

multicastFilteringPolicy	
object (Multicast filtering policy)

multicastToUnicastConversionEnabled
required
	
boolean

clientIsolationEnabled
required
	
boolean

hideName
required
	
boolean

uapsdEnabled
required
	
boolean

Indicates whether Unscheduled Automatic Power Save Delivery (U-APSD) is enabled


channel2gLockedTo6
required
	
boolean
Default: false

Locks 2.4GHz radio channel to 6 on all broadcasting devices


dtimPeriod2gLockedTo3
required
	
boolean
Default: false

Locks DTIM period to 3 for 2.4GHz radio


basicDataRateKbpsByFrequencyGHz	
object (IntegrationWifiBasicDataRateConfigurationDto)

clientFilteringPolicy	
object (IntegrationWifiClientFilteringPolicyDto)

Client connection filtering policy. Allow/restrict access to the WiFi network based on client device MAC addresses.


blackoutScheduleConfiguration	
object (Integration blackout schedule configuration)

broadcastingFrequenciesGHz
required
	
Array of numbers [ 1 .. 2147483647 ] items unique
Items Enum: 2.4 5 6

hotspotConfiguration	
object (Wifi hotspot configuration)

mloEnabled	
boolean

bandSteeringEnabled	
boolean

arpProxyEnabled
required
	
boolean

bssTransitionEnabled
required
	
boolean

advertiseDeviceName
required
	
boolean

Indicates whether the device name is advertised in beacon frames.


dtimPeriodByFrequencyGHzOverride	
object (IntegrationWifiDtimPeriodConfigurationDto)

dnsAssistanceConfiguration	
object (DNS assistance configuration)

handoffSuggestionsConfiguration	
object (IntegrationWifiHandoffSuggestionsConfigurationDto)

Suggests low-signal clients to roam to a better access point. If null, then it is disabled.

Responses
200

OK

PUT
/v1/sites/{siteId}/wifi/broadcasts/{wifiBroadcastId}
Request samples
Payload
Example
STANDARD
IOT_OPTIMIZED
STANDARD
Copy
Expand allCollapse all
{
"type": "STANDARD",
"name": "string",
"network": 
{
"type": "string"
},
"enabled": true,
"securityConfiguration": 
{
"type": "string",
"radiusConfiguration": null
},
"broadcastingDeviceFilter": 
{
"type": "string"
},
"mdnsProxyConfiguration": 
{
"mode": "string"
},
"multicastFilteringPolicy": 
{
"action": "string"
},
"multicastToUnicastConversionEnabled": true,
"clientIsolationEnabled": true,
"hideName": true,
"uapsdEnabled": true,
"channel2gLockedTo6": false,
"dtimPeriod2gLockedTo3": false,
"basicDataRateKbpsByFrequencyGHz": 
{
"5": 6000,
"2.4": 2000
},
"clientFilteringPolicy": 
{
"action": "ALLOW",
"macAddressFilter": 
[]
},
"blackoutScheduleConfiguration": 
{
"days": 
[]
},
"broadcastingFrequenciesGHz": 
[
2.4,
5
],
"hotspotConfiguration": 
{
"type": "string"
},
"mloEnabled": true,
"bandSteeringEnabled": true,
"arpProxyEnabled": true,
"bssTransitionEnabled": true,
"advertiseDeviceName": true,
"dtimPeriodByFrequencyGHzOverride": 
{
"5": 1,
"6": 1,
"2.4": 1
},
"dnsAssistanceConfiguration": 
{
"mode": "string"
},
"handoffSuggestionsConfiguration": 
{
"band5GHzRssiThreshold": -80,
"band6GHzRssiThreshold": -90
}
}
Response samples
200
Example
STANDARD
IOT_OPTIMIZED
STANDARD
Copy
Expand allCollapse all
{
"type": "STANDARD",
"id": "497f6eca-6276-4993-bfeb-53cbbbba6f08",
"name": "string",
"metadata": 
{
"origin": "string"
},
"enabled": true,
"network": 
{
"type": "string"
},
"securityConfiguration": 
{
"type": "string",
"radiusConfiguration": null
},
"broadcastingDeviceFilter": 
{
"type": "string"
},
"mdnsProxyConfiguration": 
{
"mode": "string"
},
"multicastFilteringPolicy": 
{
"action": "string"
},
"multicastToUnicastConversionEnabled": true,
"clientIsolationEnabled": true,
"hideName": true,
"uapsdEnabled": true,
"channel2gLockedTo6": true,
"dtimPeriod2gLockedTo3": true,
"basicDataRateKbpsByFrequencyGHz": 
{
"5": 6000,
"2.4": 2000
},
"clientFilteringPolicy": 
{
"action": "ALLOW",
"macAddressFilter": 
[]
},
"blackoutScheduleConfiguration": 
{
"days": 
[]
},
"broadcastingFrequenciesGHz": 
[
2.4,
5
],
"hotspotConfiguration": 
{
"type": "string"
},
"mloEnabled": true,
"bandSteeringEnabled": true,
"arpProxyEnabled": true,
"bssTransitionEnabled": true,
"advertiseDeviceName": true,
"dtimPeriodByFrequencyGHzOverride": 
{
"5": 1,
"6": 1,
"2.4": 1
},
"dnsAssistanceConfiguration": 
{
"mode": "string"
},
"handoffSuggestionsConfiguration": 
{
"band5GHzRssiThreshold": -80,
"band6GHzRssiThreshold": -90
}
}
Delete Wifi Broadcast

Delete an existing Wifi Broadcast from the specified site.

PATH PARAMETERS
wifiBroadcastId
required
	
string <uuid>

siteId
required
	
string <uuid>
QUERY PARAMETERS
force	
boolean
Default: false
Responses
200

OK

DELETE
/v1/sites/{siteId}/wifi/broadcasts/{wifiBroadcastId}
List Wifi Broadcasts

Retrieve a paginated list of all Wifi Broadcasts on a site.

Filterable properties (click to expand)
PATH PARAMETERS
siteId
required
	
string <uuid>
QUERY PARAMETERS
offset	
integer <int32> >= 0
Default: 0

limit	
integer <int32> [ 0 .. 200 ]
Default: 25

filter	
string
Responses
200

OK

GET
/v1/sites/{siteId}/wifi/broadcasts
Response samples
200
Copy
Expand allCollapse all
{
"offset": 0,
"limit": 25,
"count": 10,
"totalCount": 1000,
"data": 
[
{}
]
}
Create Wifi Broadcast

Create a new Wifi Broadcast on the specified site.

PATH PARAMETERS
siteId
required
	
string <uuid>
REQUEST BODY SCHEMA: application/json
required
type
required
	
string
STANDARD
IOT_OPTIMIZED
STANDARD

name
required
	
string

network	
object (Wifi network reference)

enabled
required
	
boolean

securityConfiguration
required
	
object (Wifi security configuration detailObject)

broadcastingDeviceFilter	
object (Broadcasting device filter)

Defines the custom scope of devices that will broadcast this WiFi network. If null, the WiFi network will be broadcast by all Access Point capable devices.


mdnsProxyConfiguration	
object (mDNS filtering configuration)

multicastFilteringPolicy	
object (Multicast filtering policy)

multicastToUnicastConversionEnabled
required
	
boolean

clientIsolationEnabled
required
	
boolean

hideName
required
	
boolean

uapsdEnabled
required
	
boolean

Indicates whether Unscheduled Automatic Power Save Delivery (U-APSD) is enabled


channel2gLockedTo6
required
	
boolean
Default: false

Locks 2.4GHz radio channel to 6 on all broadcasting devices


dtimPeriod2gLockedTo3
required
	
boolean
Default: false

Locks DTIM period to 3 for 2.4GHz radio


basicDataRateKbpsByFrequencyGHz	
object (IntegrationWifiBasicDataRateConfigurationDto)

clientFilteringPolicy	
object (IntegrationWifiClientFilteringPolicyDto)

Client connection filtering policy. Allow/restrict access to the WiFi network based on client device MAC addresses.


blackoutScheduleConfiguration	
object (Integration blackout schedule configuration)

broadcastingFrequenciesGHz
required
	
Array of numbers [ 1 .. 2147483647 ] items unique
Items Enum: 2.4 5 6

hotspotConfiguration	
object (Wifi hotspot configuration)

mloEnabled	
boolean

bandSteeringEnabled	
boolean

arpProxyEnabled
required
	
boolean

bssTransitionEnabled
required
	
boolean

advertiseDeviceName
required
	
boolean

Indicates whether the device name is advertised in beacon frames.


dtimPeriodByFrequencyGHzOverride	
object (IntegrationWifiDtimPeriodConfigurationDto)

dnsAssistanceConfiguration	
object (DNS assistance configuration)

handoffSuggestionsConfiguration	
object (IntegrationWifiHandoffSuggestionsConfigurationDto)

Suggests low-signal clients to roam to a better access point. If null, then it is disabled.

Responses
201

Created

POST
/v1/sites/{siteId}/wifi/broadcasts
Request samples
Payload
Example
STANDARD
IOT_OPTIMIZED
STANDARD
Copy
Expand allCollapse all
{
"type": "STANDARD",
"name": "string",
"network": 
{
"type": "string"
},
"enabled": true,
"securityConfiguration": 
{
"type": "string",
"radiusConfiguration": null
},
"broadcastingDeviceFilter": 
{
"type": "string"
},
"mdnsProxyConfiguration": 
{
"mode": "string"
},
"multicastFilteringPolicy": 
{
"action": "string"
},
"multicastToUnicastConversionEnabled": true,
"clientIsolationEnabled": true,
"hideName": true,
"uapsdEnabled": true,
"channel2gLockedTo6": false,
"dtimPeriod2gLockedTo3": false,
"basicDataRateKbpsByFrequencyGHz": 
{
"5": 6000,
"2.4": 2000
},
"clientFilteringPolicy": 
{
"action": "ALLOW",
"macAddressFilter": 
[]
},
"blackoutScheduleConfiguration": 
{
"days": 
[]
},
"broadcastingFrequenciesGHz": 
[
2.4,
5
],
"hotspotConfiguration": 
{
"type": "string"
},
"mloEnabled": true,
"bandSteeringEnabled": true,
"arpProxyEnabled": true,
"bssTransitionEnabled": true,
"advertiseDeviceName": true,
"dtimPeriodByFrequencyGHzOverride": 
{
"5": 1,
"6": 1,
"2.4": 1
},
"dnsAssistanceConfiguration": 
{
"mode": "string"
},
"handoffSuggestionsConfiguration": 
{
"band5GHzRssiThreshold": -80,
"band6GHzRssiThreshold": -90
}
}
Response samples
201
Example
STANDARD
IOT_OPTIMIZED
STANDARD
Copy
Expand allCollapse all
{
"type": "STANDARD",
"id": "497f6eca-6276-4993-bfeb-53cbbbba6f08",
"name": "string",
"metadata": 
{
"origin": "string"
},
"enabled": true,
"network": 
{
"type": "string"
},
"securityConfiguration": 
{
"type": "string",
"radiusConfiguration": null
},
"broadcastingDeviceFilter": 
{
"type": "string"
},
"mdnsProxyConfiguration": 
{
"mode": "string"
},
"multicastFilteringPolicy": 
{
"action": "string"
},
"multicastToUnicastConversionEnabled": true,
"clientIsolationEnabled": true,
"hideName": true,
"uapsdEnabled": true,
"channel2gLockedTo6": true,
"dtimPeriod2gLockedTo3": true,
"basicDataRateKbpsByFrequencyGHz": 
{
"5": 6000,
"2.4": 2000
},
"clientFilteringPolicy": 
{
"action": "ALLOW",
"macAddressFilter": 
[]
},
"blackoutScheduleConfiguration": 
{
"days": 
[]
},
"broadcastingFrequenciesGHz": 
[
2.4,
5
],
"hotspotConfiguration": 
{
"type": "string"
},
"mloEnabled": true,
"bandSteeringEnabled": true,
"arpProxyEnabled": true,
"bssTransitionEnabled": true,
"advertiseDeviceName": true,
"dtimPeriodByFrequencyGHzOverride": 
{
"5": 1,
"6": 1,
"2.4": 1
},
"dnsAssistanceConfiguration": 
{
"mode": "string"
},
"handoffSuggestionsConfiguration": 
{
"band5GHzRssiThreshold": -80,
"band6GHzRssiThreshold": -90
}
}
Hotspot

Endpoints for managing guest access via Hotspot vouchers — create, list, or revoke vouchers and track their usage and expiration. List the guests signed in through the Hotspot, end their access by room, voucher or device, and issue or revoke their personal WiFi passwords.

List Vouchers

Retrieve a paginated list of Hotspot vouchers.

Filterable properties (click to expand)
PATH PARAMETERS
siteId
required
	
string <uuid>
QUERY PARAMETERS
offset	
integer <int32> >= 0
Default: 0

limit	
integer <int32> [ 0 .. 1000 ]
Default: 100

filter	
string
Responses
200

OK

GET
/v1/sites/{siteId}/hotspot/vouchers
Response samples
200
Copy
Expand allCollapse all
{
"offset": 0,
"limit": 25,
"count": 10,
"totalCount": 1000,
"data": 
[
{}
]
}
Generate Vouchers

Create one or more Hotspot vouchers.

PATH PARAMETERS
siteId
required
	
string <uuid>
REQUEST BODY SCHEMA: application/json
required
count	
integer <int32> [ 1 .. 1000 ]
Default: 1

Number of vouchers to generate


name
required
	
string non-empty

Voucher note, duplicated across all generated vouchers


authorizedGuestLimit	
integer <int64> >= 1

(Optional) limit for how many different guests can use the same voucher to authorize network access


timeLimitMinutes
required
	
integer <int64> [ 1 .. 1000000 ]

How long (in minutes) the voucher will provide access to the network since authorization of the first guest. Subsequently connected guests, if allowed, will share the same expiration time.


dataUsageLimitMBytes	
integer <int64> [ 1 .. 1048576 ]

(Optional) data usage limit in megabytes


rxRateLimitKbps	
integer <int64> [ 2 .. 100000 ]

(Optional) download rate limit in kilobits per second


txRateLimitKbps	
integer <int64> [ 2 .. 100000 ]

(Optional) upload rate limit in kilobits per second

Responses
201

Created

POST
/v1/sites/{siteId}/hotspot/vouchers
Request samples
Payload
Copy
{
"count": 1,
"name": "string",
"authorizedGuestLimit": 1,
"timeLimitMinutes": 1,
"dataUsageLimitMBytes": 1,
"rxRateLimitKbps": 2,
"txRateLimitKbps": 2
}
Response samples
201
Copy
Expand allCollapse all
{
"vouchers": 
[
{}
]
}
Delete Vouchers

Remove Hotspot vouchers based on the specified filter criteria.

Filterable properties (click to expand)
PATH PARAMETERS
siteId
required
	
string <uuid>
QUERY PARAMETERS
filter
required
	
string
Responses
200

OK

DELETE
/v1/sites/{siteId}/hotspot/vouchers
Response samples
200
Copy
{
"vouchersDeleted": 0
}
Issue Personal WiFi Password

Give the guest a new generated personal WiFi password, also when the guest has none yet. Within seconds it replaces the current one on the access points, so the old password no longer lets a device join. Like a password from the Hotspot portal, it is sent to the guest data webhook as personal_wifi_password.created when that event is on. Answers 409 when no password can be issued now: personal WiFi passwords are off, their WiFi cannot be used, or the site has reached its limit of active personal WiFi passwords.

PATH PARAMETERS
guestId
required
	
string <uuid>

siteId
required
	
string <uuid>
Responses
201

Created

POST
/v1/sites/{siteId}/hotspot/guests/{guestId}/personal-wifi-password
Response samples
201
Copy
{
"ssid": "Hotel Guests",
"chosenByGuest": true,
"password": "string"
}
Revoke Personal WiFi Password

Remove the guest's personal WiFi password; within seconds it is removed from the access points, so it no longer lets a device join. The guest's Hotspot access stays, and while it lasts the guest can get a new password on the Hotspot portal; to stop that, end the guest's access.

PATH PARAMETERS
guestId
required
	
string <uuid>

siteId
required
	
string <uuid>
Responses
200

OK

DELETE
/v1/sites/{siteId}/hotspot/guests/{guestId}/personal-wifi-password
Get Voucher Details

Retrieve details of a specific Hotspot voucher.

PATH PARAMETERS
voucherId
required
	
string <uuid>

siteId
required
	
string <uuid>
Responses
200

OK

GET
/v1/sites/{siteId}/hotspot/vouchers/{voucherId}
Response samples
200
Copy
{
"id": "497f6eca-6276-4993-bfeb-53cbbbba6f08",
"createdAt": "2019-08-24T14:15:22Z",
"name": "hotel-guest",
"code": 4861409510,
"authorizedGuestLimit": 1,
"authorizedGuestCount": 0,
"activatedAt": "2019-08-24T14:15:22Z",
"expiresAt": "2019-08-24T14:15:22Z",
"expired": true,
"timeLimitMinutes": 1440,
"dataUsageLimitMBytes": 1024,
"rxRateLimitKbps": 1000,
"txRateLimitKbps": 1000
}
Delete Voucher

Remove a specific Hotspot voucher.

PATH PARAMETERS
voucherId
required
	
string <uuid>

siteId
required
	
string <uuid>
Responses
200

OK

DELETE
/v1/sites/{siteId}/hotspot/vouchers/{voucherId}
Response samples
200
Copy
{
"vouchersDeleted": 0
}
List Hotspot Guests

Retrieve a paginated list of the guests whose Hotspot access is active, earliest sign-in first. Each entry is one guest authorization. The personal WiFi password is included for admin API keys, unless the guest chose it. At most 10,000 matching guests are returned; when more match, those whose access ends soonest are left out, so narrow the list with the authorization.expiresAt or authorization.authorizedAt filters.

Filterable properties (click to expand)
PATH PARAMETERS
siteId
required
	
string <uuid>
QUERY PARAMETERS
offset	
integer <int32> >= 0
Default: 0

limit	
integer <int32> [ 0 .. 200 ]
Default: 25

filter	
string
Responses
200

OK

GET
/v1/sites/{siteId}/hotspot/guests
Response samples
200
Copy
Expand allCollapse all
{
"offset": 0,
"limit": 25,
"count": 10,
"totalCount": 1000,
"data": 
[
{}
]
}
End Hotspot Guest Access by Filter

End network access for every guest device that matches the filter, for example all guests in a room (guestDetails.roomNumber.eq('101')) or of a voucher (authorization.voucherId.eq(<voucher ID>)). A MAC address is matched in lowercase with colons: macAddress.eq('aa:bb:cc:dd:ee:ff').

Each call ends up to 500 devices and returns how many it ended in unauthorizedGuestDeviceCount. Repeat the call until it returns 0. A failed call is safe to repeat.

To end the guests of a voucher, call this before deleting the voucher: once the voucher is deleted, its guests no longer match voucherId.

Filterable properties (click to expand)
PATH PARAMETERS
siteId
required
	
string <uuid>
QUERY PARAMETERS
filter
required
	
string
Responses
200

OK

DELETE
/v1/sites/{siteId}/hotspot/guests
Response samples
200
Copy
{
"unauthorizedGuestDeviceCount": 1
}
Get Hotspot Guest Details

Retrieve a guest whose Hotspot access is active.

PATH PARAMETERS
guestId
required
	
string <uuid>

siteId
required
	
string <uuid>
Responses
200

OK

GET
/v1/sites/{siteId}/hotspot/guests/{guestId}
Response samples
200
Copy
Expand allCollapse all
{
"id": "497f6eca-6276-4993-bfeb-53cbbbba6f08",
"macAddress": "ba:42:8b:0d:f4:9c",
"authorization": 
{
"authorizedAt": "2019-08-24T14:15:22Z",
"authorizationMethod": "VOUCHER",
"expiresAt": "2019-08-24T14:15:22Z",
"voucherId": "6cb0661e-2e4e-4995-b716-8eb270216a9e",
"dataUsageLimitMBytes": 1024,
"rxRateLimitKbps": 1000,
"txRateLimitKbps": 1000,
"usage": 
{}
},
"guestDetails": 
{
"roomNumber": 101,
"firstName": "Jane",
"lastName": "Doe",
"email": "jane.doe@example.com"
},
"personalWifiPassword": 
{
"ssid": "Hotel Guests",
"chosenByGuest": true,
"password": "string"
}
}
End Hotspot Guest Access

End the network access of the guest's device, also when it is offline: every active authorization of the device ends and the device is disconnected. The guest stays in the Hotspot guest history.

PATH PARAMETERS
guestId
required
	
string <uuid>

siteId
required
	
string <uuid>
Responses
200

OK

DELETE
/v1/sites/{siteId}/hotspot/guests/{guestId}
Response samples
200
Copy
{
"unauthorizedGuestDeviceCount": 1
}
Hotspot Webhooks & External Authorization

Describes the calls the Hotspot makes to your own system: webhooks that report guest sign-ins, the end of a guest's access and personal WiFi passwords, and External Authorization, which asks your system whether a guest may go online.

All calls are POST requests with a JSON body, sent from the console to the HTTPS URL set on the Hotspot page.

Headers
Content-Type: application/json; charset=UTF-8
User-Agent: UniFi-Network-Webhook
X-UniFi-Event: the event name, same as event in the body
X-UniFi-Signature: t=<unix seconds>,v1=<hex HMAC-SHA256>, sent when signing is on
Verifying the Signature

Compute HMAC-SHA256(secret, "<t>.<raw request body>"), hex-encode it and compare it with v1 in constant time. Reject requests whose t is more than a few minutes old. The whsec_… secret is shown on the Hotspot page. Webhook signing is optional, but personal WiFi passwords and voucher codes are only sent while it is on. External Authorization is always signed.

Common Fields
event, site_id, sent_at (unix seconds)
guest.mac
guest.email, guest.first_name, guest.last_name, guest.room_number, guest.marketing_opt_in: only when the portal collected them
guest.custom_fields: the External Authorization custom fields the guest filled in, by field id, for example {"student_id": "S1234567"}; left out when there are none

Fields without a value are left out.

Webhooks

Reply with any 2xx status within 10 seconds; the body is ignored. Check event (or X-UniFi-Event): new event types may be added to the same URL, so reply 2xx to events you don't handle. Guest data webhooks are retried after 5 seconds, 30 seconds, 2 minutes and 10 minutes when your host can't be resolved or reached, does not reply within 10 seconds, or answers with HTTP 429 or 5xx. A retry sends the same body byte for byte, so drop a repeat only when the whole body matches one already received: event, guest.mac and sent_at alone are not unique, because two authorizations of one device can be reported in the same second. Because of retries, events can arrive out of order, up to about 13 minutes late: sent_at is set when the event happens and stays the same on every retry, so for each guest keep the event with the newest sent_at, not the one that arrived last (the signature's t is new on every attempt). Retries wait in memory and are dropped when UniFi Network restarts.

guest.signed_in

Sent when a guest signs in on the portal. For a voucher sign-in, voucher_name is the voucher's name, when it has one, and voucher_code its code, sent only while signing is on.

{
  "event": "guest.signed_in",
  "site_id": "59fe2095-8b3b-4886-a7b9-dd71f78517ef",
  "guest": { "mac": "ba:42:8b:0d:f4:9c", "email": "guest@example.com" },
  "access_point_mac": "84:78:48:1a:8e:53",
  "ssid": "Hotel Guest",
  "authorized_by": "voucher",
  "authorized_at": 1793197902,
  "expires_at": 1793226702,
  "voucher_code": "4627193850",
  "voucher_name": "Room 412",
  "sent_at": 1793197902
}

guest.access_ended

Sent when a guest's access ends, normally once, also for access given by an admin or through the API. reason is expired when the time ran out, data_limit_reached when the guest used up the data limit, or unauthorized when an admin or an API call ended it; ended_at is when it ended. The console notices expired when it next sees the guest's device on the guest WiFi within a day of the end, so it can come late, and not at all for a device that left or moved to its personal WiFi network; expires_at in guest.signed_in tells when access is due to end. No event is sent when a RADIUS Disconnect ends the access, or when the Integration API authorizes a client that is already authorized and so replaces its access.

{
  "event": "guest.access_ended",
  "site_id": "59fe2095-8b3b-4886-a7b9-dd71f78517ef",
  "guest": { "mac": "ba:42:8b:0d:f4:9c", "email": "guest@example.com" },
  "reason": "data_limit_reached",
  "authorized_by": "voucher",
  "authorized_at": 1793197902,
  "ended_at": 1793215110,
  "sent_at": 1793215112
}

personal_wifi_password.created

Sent when a guest gets their own WiFi password, also when it replaces the guest's earlier one (previous_password_replaced is then true). Uses the same URL and secret as the guest data webhook; turning it on needs signing, and the password is only sent in a signed request. When the guest chose the password themselves, chosen_by_guest is true and the password is left out.

{
  "event": "personal_wifi_password.created",
  "site_id": "59fe2095-8b3b-4886-a7b9-dd71f78517ef",
  "guest": { "mac": "ba:42:8b:0d:f4:9c", "email": "guest@example.com" },
  "ssid": "Hotel Residents",
  "password": "smart-despair-already-9192",
  "chosen_by_guest": false,
  "previous_password_replaced": false,
  "expires_at": 1793226702,
  "sent_at": 1793197902
}

test

Sent by the Test button: event, site_id and sent_at only.

External Authorization

The guest fills in the portal form, the console sends guest.verify to your URL and waits for your answer. When you approve, the console authorizes the guest itself; no other API call is needed.

{
  "event": "guest.verify",
  "site_id": "59fe2095-8b3b-4886-a7b9-dd71f78517ef",
  "guest": {
    "mac": "7e:a9:85:8b:ca:5b",
    "email": "guest@example.com",
    "first_name": "Jane",
    "last_name": "Doe",
    "room_number": "101",
    "custom_fields": {"student_id": "S1234567"},
    "marketing_opt_in": true
  },
  "access_point_mac": "94:2a:6f:42:e8:d3",
  "ssid": "Hotel Guest",
  "sent_at": 1793276267
}


Reply with a 2xx status and a JSON body of at most 4 KB:

{"approved": true}: the guest goes online for the Hotspot's usual duration;
{"approved": true, "expires_at": 1793300000}: the guest goes online until that time (unix seconds, at most 1,000,000 minutes ahead, the longest a voucher can last);
{"approved": false}: the portal tells the guest their details could not be verified.

An approval can also set the guest's own limits, like a voucher:

rate_limit_up_kbps, rate_limit_down_kbps: upload and download speed, 2 to 100000 kbps;
data_limit_mb: data the guest may use, 1 to 1048576 MB.

When any of them is set, it replaces the WiFi's speed limits for this guest, and one left out means no limit. For example {"approved": true, "rate_limit_down_kbps": 10000, "data_limit_mb": 500}.

With Personal WiFi Password on, personal_wifi_vlan (1 to 4094) puts the guest's personal password on that VLAN, for example {"approved": true, "personal_wifi_vlan": 20}. It must be the VLAN of the personal WiFi's own network or of a network on its private pre-shared key list, since only those reach the access points; any other VLAN gives the guest the usual personal WiFi network.

Any other answer, including a limit, VLAN or expires_at outside these ranges, is treated as a rejection. Without an answer within the configured timeout (60 seconds by default), or on a non-2xx status, the guest is not let online. A guest device can try at most 5 times in 10 minutes.

Firewall

Endpoints for managing custom firewall zones and policies within a site. Define or update network segmentation and security boundaries.

Get Firewall Zone

Get a firewall zone on a site.

PATH PARAMETERS
firewallZoneId
required
	
string <uuid>

siteId
required
	
string <uuid>
Responses
200

OK

GET
/v1/sites/{siteId}/firewall/zones/{firewallZoneId}
Response samples
200
Copy
Expand allCollapse all
{
"id": "ffcdb32c-6278-4364-8947-df4f77118df8",
"name": "Hotspot|My custom zone",
"networkIds": 
[
"dfb21062-8ea0-4dca-b1d8-1eb3da00e58b"
],
"metadata": 
{
"origin": "string"
}
}
Update Firewall Zone

Update a firewall zone on a site.

PATH PARAMETERS
firewallZoneId
required
	
string <uuid>

siteId
required
	
string <uuid>
REQUEST BODY SCHEMA: application/json
required
name
required
	
string

Name of a firewall zone


networkIds
required
	
Array of strings <uuid> >= 0 items [ items <uuid > ]

List of Network IDs

Responses
200

OK

PUT
/v1/sites/{siteId}/firewall/zones/{firewallZoneId}
Request samples
Payload
Copy
Expand allCollapse all
{
"name": "Hotspot|My custom zone",
"networkIds": 
[
"dfb21062-8ea0-4dca-b1d8-1eb3da00e58b"
]
}
Response samples
200
Copy
Expand allCollapse all
{
"id": "ffcdb32c-6278-4364-8947-df4f77118df8",
"name": "Hotspot|My custom zone",
"networkIds": 
[
"dfb21062-8ea0-4dca-b1d8-1eb3da00e58b"
],
"metadata": 
{
"origin": "string"
}
}
Delete Custom Firewall Zone

Delete a custom firewall zone from a site.

PATH PARAMETERS
firewallZoneId
required
	
string <uuid>

siteId
required
	
string <uuid>
Responses
200

OK

DELETE
/v1/sites/{siteId}/firewall/zones/{firewallZoneId}
Get Firewall Policy

Retrieve specific firewall policy.

PATH PARAMETERS
firewallPolicyId
required
	
string <uuid>

siteId
required
	
string <uuid>
Responses
200

OK

GET
/v1/sites/{siteId}/firewall/policies/{firewallPolicyId}
Response samples
200
Copy
Expand allCollapse all
{
"id": "497f6eca-6276-4993-bfeb-53cbbbba6f08",
"enabled": true,
"name": "My firewall policy",
"description": "A description for my firewall policy",
"index": 0,
"action": 
{
"type": "string"
},
"source": 
{
"zoneId": "c3920607-5069-4ac3-ba10-00754e7a8e8b",
"trafficFilter": 
{}
},
"destination": 
{
"zoneId": "c3920607-5069-4ac3-ba10-00754e7a8e8b",
"trafficFilter": 
{}
},
"ipProtocolScope": 
{
"ipVersion": "string"
},
"connectionStateFilter": 
[
"NEW"
],
"ipsecFilter": "MATCH_ENCRYPTED",
"loggingEnabled": true,
"reportFlowEnabled": true,
"schedule": 
{
"mode": "string"
},
"metadata": 
{
"origin": "string"
}
}
Update Firewall Policy

Update an existing firewall policy on a site.

PATH PARAMETERS
firewallPolicyId
required
	
string <uuid>

siteId
required
	
string <uuid>
REQUEST BODY SCHEMA: application/json
required
enabled
required
	
boolean

name
required
	
string non-empty

description	
string

action
required
	
object (Firewall policy action)

Defines action for matched traffic.


source
required
	
object (Firewall policy source)

destination
required
	
object (Firewall policy destination)

ipProtocolScope
required
	
object (Firewall policy IP protocol scope)

Defines rules for matching by IP version and protocol.


connectionStateFilter	
Array of strings [ 1 .. 2147483647 ] items unique
Items Enum: "NEW" "INVALID" "ESTABLISHED" "RELATED"

Match on firewall connection state. If null, matches all connection states.


ipsecFilter	
string
Enum: "MATCH_ENCRYPTED" "MATCH_NOT_ENCRYPTED"

Match on traffic encrypted, or not encrypted by IPsec. If null, matches all traffic.


loggingEnabled
required
	
boolean

Generate syslog entries when traffic is matched. Such entries are sent to a remote syslog server.


reportFlowEnabled	
boolean

Report traffic matched by this policy in Insights Flows. Defaults to true when omitted.


schedule	
object (Firewall schedule)

Defines date and time when the entity is active. If null, the entity is always active.

Responses
200

OK

PUT
/v1/sites/{siteId}/firewall/policies/{firewallPolicyId}
Request samples
Payload
Copy
Expand allCollapse all
{
"enabled": true,
"name": "My firewall policy",
"description": "A description for my firewall policy",
"action": 
{
"type": "string"
},
"source": 
{
"zoneId": "c3920607-5069-4ac3-ba10-00754e7a8e8b",
"trafficFilter": 
{}
},
"destination": 
{
"zoneId": "c3920607-5069-4ac3-ba10-00754e7a8e8b",
"trafficFilter": 
{}
},
"ipProtocolScope": 
{
"ipVersion": "string"
},
"connectionStateFilter": 
[
"NEW"
],
"ipsecFilter": "MATCH_ENCRYPTED",
"loggingEnabled": true,
"reportFlowEnabled": true,
"schedule": 
{
"mode": "string"
}
}
Response samples
200
Copy
Expand allCollapse all
{
"id": "497f6eca-6276-4993-bfeb-53cbbbba6f08",
"enabled": true,
"name": "My firewall policy",
"description": "A description for my firewall policy",
"index": 0,
"action": 
{
"type": "string"
},
"source": 
{
"zoneId": "c3920607-5069-4ac3-ba10-00754e7a8e8b",
"trafficFilter": 
{}
},
"destination": 
{
"zoneId": "c3920607-5069-4ac3-ba10-00754e7a8e8b",
"trafficFilter": 
{}
},
"ipProtocolScope": 
{
"ipVersion": "string"
},
"connectionStateFilter": 
[
"NEW"
],
"ipsecFilter": "MATCH_ENCRYPTED",
"loggingEnabled": true,
"reportFlowEnabled": true,
"schedule": 
{
"mode": "string"
},
"metadata": 
{
"origin": "string"
}
}
Delete Firewall Policy

Delete an existing firewall policy on a site.

PATH PARAMETERS
firewallPolicyId
required
	
string <uuid>

siteId
required
	
string <uuid>
Responses
200

OK

DELETE
/v1/sites/{siteId}/firewall/policies/{firewallPolicyId}
Patch Firewall Policy

Patch an existing firewall policy on a site.

PATH PARAMETERS
firewallPolicyId
required
	
string <uuid>

siteId
required
	
string <uuid>
REQUEST BODY SCHEMA: application/json
required
loggingEnabled	
boolean

reportFlowEnabled	
boolean

Report traffic matched by this policy in Insights Flows. Ignored for the predefined Allow Return Traffic policies and the predefined policies allowing only multicast or IPv6 neighbor discovery traffic, which are never reported.

Responses
200

OK

PATCH
/v1/sites/{siteId}/firewall/policies/{firewallPolicyId}
Request samples
Payload
Copy
{
"loggingEnabled": true,
"reportFlowEnabled": true
}
Response samples
200
Copy
Expand allCollapse all
{
"id": "497f6eca-6276-4993-bfeb-53cbbbba6f08",
"enabled": true,
"name": "My firewall policy",
"description": "A description for my firewall policy",
"index": 0,
"action": 
{
"type": "string"
},
"source": 
{
"zoneId": "c3920607-5069-4ac3-ba10-00754e7a8e8b",
"trafficFilter": 
{}
},
"destination": 
{
"zoneId": "c3920607-5069-4ac3-ba10-00754e7a8e8b",
"trafficFilter": 
{}
},
"ipProtocolScope": 
{
"ipVersion": "string"
},
"connectionStateFilter": 
[
"NEW"
],
"ipsecFilter": "MATCH_ENCRYPTED",
"loggingEnabled": true,
"reportFlowEnabled": true,
"schedule": 
{
"mode": "string"
},
"metadata": 
{
"origin": "string"
}
}
Get User-Defined Firewall Policy Ordering

Retrieve user-defined firewall policy ordering for a specific source/destination zone pair.

PATH PARAMETERS
siteId
required
	
string <uuid>
QUERY PARAMETERS
sourceFirewallZoneId
required
	
string <uuid>

destinationFirewallZoneId
required
	
string <uuid>
Responses
200

OK

GET
/v1/sites/{siteId}/firewall/policies/ordering
Response samples
200
Copy
Expand allCollapse all
{
"orderedFirewallPolicyIds": 
{
"beforeSystemDefined": 
[],
"afterSystemDefined": 
[]
}
}
Reorder User-Defined Firewall Policies

Reorder user-defined firewall policies for a specific source/destination zone pair.

PATH PARAMETERS
siteId
required
	
string <uuid>
QUERY PARAMETERS
sourceFirewallZoneId
required
	
string <uuid>

destinationFirewallZoneId
required
	
string <uuid>
REQUEST BODY SCHEMA: application/json
required
orderedFirewallPolicyIds
required
	
object (Ordered firewall policy IDs)
Responses
200

OK

PUT
/v1/sites/{siteId}/firewall/policies/ordering
Request samples
Payload
Copy
Expand allCollapse all
{
"orderedFirewallPolicyIds": 
{
"beforeSystemDefined": 
[],
"afterSystemDefined": 
[]
}
}
Response samples
200
Copy
Expand allCollapse all
{
"orderedFirewallPolicyIds": 
{
"beforeSystemDefined": 
[],
"afterSystemDefined": 
[]
}
}
List Firewall Zones

Retrieve a list of all firewall zones on a site.

Filterable properties (click to expand)
PATH PARAMETERS
siteId
required
	
string <uuid>
QUERY PARAMETERS
offset	
integer <int32> >= 0
Default: 0

limit	
integer <int32> [ 0 .. 200 ]
Default: 25

filter	
string
Responses
200

OK

GET
/v1/sites/{siteId}/firewall/zones
Response samples
200
Copy
Expand allCollapse all
{
"offset": 0,
"limit": 25,
"count": 10,
"totalCount": 1000,
"data": 
[
{}
]
}
Create Custom Firewall Zone

Create a new custom firewall zone on a site.

PATH PARAMETERS
siteId
required
	
string <uuid>
REQUEST BODY SCHEMA: application/json
required
name
required
	
string

Name of a firewall zone


networkIds
required
	
Array of strings <uuid> >= 0 items [ items <uuid > ]

List of Network IDs

Responses
201

Created

POST
/v1/sites/{siteId}/firewall/zones
Request samples
Payload
Copy
Expand allCollapse all
{
"name": "Hotspot|My custom zone",
"networkIds": 
[
"dfb21062-8ea0-4dca-b1d8-1eb3da00e58b"
]
}
Response samples
201
Copy
Expand allCollapse all
{
"id": "ffcdb32c-6278-4364-8947-df4f77118df8",
"name": "Hotspot|My custom zone",
"networkIds": 
[
"dfb21062-8ea0-4dca-b1d8-1eb3da00e58b"
],
"metadata": 
{
"origin": "string"
}
}
List Firewall Policies

Retrieve a list of all firewall policies on a site.

Filterable properties (click to expand)
PATH PARAMETERS
siteId
required
	
string <uuid>
QUERY PARAMETERS
offset	
integer <int32> >= 0
Default: 0

limit	
integer <int32> [ 0 .. 200 ]
Default: 25

filter	
string
Responses
200

OK

GET
/v1/sites/{siteId}/firewall/policies
Response samples
200
Copy
Expand allCollapse all
{
"offset": 0,
"limit": 25,
"count": 10,
"totalCount": 1000,
"data": 
[
{}
]
}
Create Firewall Policy

Create a new firewall policy on a site.

PATH PARAMETERS
siteId
required
	
string <uuid>
REQUEST BODY SCHEMA: application/json
required
enabled
required
	
boolean

name
required
	
string non-empty

description	
string

action
required
	
object (Firewall policy action)

Defines action for matched traffic.


source
required
	
object (Firewall policy source)

destination
required
	
object (Firewall policy destination)

ipProtocolScope
required
	
object (Firewall policy IP protocol scope)

Defines rules for matching by IP version and protocol.


connectionStateFilter	
Array of strings [ 1 .. 2147483647 ] items unique
Items Enum: "NEW" "INVALID" "ESTABLISHED" "RELATED"

Match on firewall connection state. If null, matches all connection states.


ipsecFilter	
string
Enum: "MATCH_ENCRYPTED" "MATCH_NOT_ENCRYPTED"

Match on traffic encrypted, or not encrypted by IPsec. If null, matches all traffic.


loggingEnabled
required
	
boolean

Generate syslog entries when traffic is matched. Such entries are sent to a remote syslog server.


reportFlowEnabled	
boolean

Report traffic matched by this policy in Insights Flows. Defaults to true when omitted.


schedule	
object (Firewall schedule)

Defines date and time when the entity is active. If null, the entity is always active.

Responses
201

Created

POST
/v1/sites/{siteId}/firewall/policies
Request samples
Payload
Copy
Expand allCollapse all
{
"enabled": true,
"name": "My firewall policy",
"description": "A description for my firewall policy",
"action": 
{
"type": "string"
},
"source": 
{
"zoneId": "c3920607-5069-4ac3-ba10-00754e7a8e8b",
"trafficFilter": 
{}
},
"destination": 
{
"zoneId": "c3920607-5069-4ac3-ba10-00754e7a8e8b",
"trafficFilter": 
{}
},
"ipProtocolScope": 
{
"ipVersion": "string"
},
"connectionStateFilter": 
[
"NEW"
],
"ipsecFilter": "MATCH_ENCRYPTED",
"loggingEnabled": true,
"reportFlowEnabled": true,
"schedule": 
{
"mode": "string"
}
}
Response samples
201
Copy
Expand allCollapse all
{
"id": "497f6eca-6276-4993-bfeb-53cbbbba6f08",
"enabled": true,
"name": "My firewall policy",
"description": "A description for my firewall policy",
"index": 0,
"action": 
{
"type": "string"
},
"source": 
{
"zoneId": "c3920607-5069-4ac3-ba10-00754e7a8e8b",
"trafficFilter": 
{}
},
"destination": 
{
"zoneId": "c3920607-5069-4ac3-ba10-00754e7a8e8b",
"trafficFilter": 
{}
},
"ipProtocolScope": 
{
"ipVersion": "string"
},
"connectionStateFilter": 
[
"NEW"
],
"ipsecFilter": "MATCH_ENCRYPTED",
"loggingEnabled": true,
"reportFlowEnabled": true,
"schedule": 
{
"mode": "string"
},
"metadata": 
{
"origin": "string"
}
}
Access Control (ACL Rules)

Endpoints for creating, listing, and managing ACL (Access Control List) rule that enforce traffic filtering across devices and networks.

Get ACL Rule
PATH PARAMETERS
aclRuleId
required
	
string <uuid>

siteId
required
	
string <uuid>
Responses
200

OK

GET
/v1/sites/{siteId}/acl-rules/{aclRuleId}
Response samples
200
Example
IPV4
MAC
IPV4
Copy
Expand allCollapse all
{
"type": "IPV4",
"id": "497f6eca-6276-4993-bfeb-53cbbbba6f08",
"enabled": true,
"name": "string",
"description": "string",
"action": "ALLOW|BLOCK",
"enforcingDeviceFilter": 
{
"type": "string"
},
"index": 0,
"sourceFilter": null,
"destinationFilter": null,
"metadata": 
{
"origin": "string"
},
"protocolFilter": 
[
"TCP"
]
}
Update ACL Rule

Update an existing user defined ACL rule on a site.

PATH PARAMETERS
aclRuleId
required
	
string <uuid>

siteId
required
	
string <uuid>
REQUEST BODY SCHEMA: application/json
required
type
required
	
string
IPV4
MAC
IPV4

enabled
required
	
boolean

name
required
	
string non-empty

ACL rule name


description	
string

ACL rule description


action
required
	
string
Enum: "ALLOW" "BLOCK"

ACL rule action


enforcingDeviceFilter	
object (ACL rule device filter)

IDs of the Switch-capable devices used to enforce the ACL rule. When null, the rule will be provisioned to all switches on the site.


index	
integer <int32> >= 0
Deprecated

ACL rule index. This property is deprecated and has no effect. Use the dedicated ACL rule reordering endpoint.


sourceFilter	
object

Traffic source filter


destinationFilter	
object

Traffic destination filter


protocolFilter	
Array of strings [ 1 .. 2147483647 ] items unique
Items Enum: "TCP" "UDP"

Protocols this ACL rule will be applied to. When null, the rule will be applied to all protocols.

Responses
200

OK

PUT
/v1/sites/{siteId}/acl-rules/{aclRuleId}
Request samples
Payload
Example
IPV4
MAC
IPV4
Copy
Expand allCollapse all
{
"type": "IPV4",
"enabled": true,
"name": "string",
"description": "string",
"action": "ALLOW|BLOCK",
"enforcingDeviceFilter": 
{
"type": "string"
},
"index": 0,
"sourceFilter": 
{
"type": "string"
},
"destinationFilter": 
{
"type": "string"
},
"protocolFilter": 
[
"TCP"
]
}
Response samples
200
Example
IPV4
MAC
IPV4
Copy
Expand allCollapse all
{
"type": "IPV4",
"id": "497f6eca-6276-4993-bfeb-53cbbbba6f08",
"enabled": true,
"name": "string",
"description": "string",
"action": "ALLOW|BLOCK",
"enforcingDeviceFilter": 
{
"type": "string"
},
"index": 0,
"sourceFilter": null,
"destinationFilter": null,
"metadata": 
{
"origin": "string"
},
"protocolFilter": 
[
"TCP"
]
}
Delete ACL Rule

Delete an existing user defined ACL rule on a site.

PATH PARAMETERS
aclRuleId
required
	
string <uuid>

siteId
required
	
string <uuid>
Responses
200

OK

DELETE
/v1/sites/{siteId}/acl-rules/{aclRuleId}
Get User-Defined ACL Rule Ordering

Retrieve user-defined ACL rule ordering on a site.

PATH PARAMETERS
siteId
required
	
string <uuid>
Responses
200

OK

GET
/v1/sites/{siteId}/acl-rules/ordering
Response samples
200
Copy
Expand allCollapse all
{
"orderedAclRuleIds": 
[
"497f6eca-6276-4993-bfeb-53cbbbba6f08"
]
}
Reorder User-Defined ACL Rules

Reorder user-defined ACL rules on a site.

PATH PARAMETERS
siteId
required
	
string <uuid>
REQUEST BODY SCHEMA: application/json
required
orderedAclRuleIds
required
	
Array of strings <uuid> [ items <uuid > ]
Responses
200

OK

PUT
/v1/sites/{siteId}/acl-rules/ordering
Request samples
Payload
Copy
Expand allCollapse all
{
"orderedAclRuleIds": 
[
"497f6eca-6276-4993-bfeb-53cbbbba6f08"
]
}
Response samples
200
Copy
Expand allCollapse all
{
"orderedAclRuleIds": 
[
"497f6eca-6276-4993-bfeb-53cbbbba6f08"
]
}
List ACL Rules

Retrieve a paginated list of all ACL rules on a site.

Filterable properties (click to expand)
PATH PARAMETERS
siteId
required
	
string <uuid>
QUERY PARAMETERS
offset	
integer <int32> >= 0
Default: 0

limit	
integer <int32> [ 0 .. 200 ]
Default: 25

filter	
string
Responses
200

OK

GET
/v1/sites/{siteId}/acl-rules
Response samples
200
Copy
Expand allCollapse all
{
"offset": 0,
"limit": 25,
"count": 10,
"totalCount": 1000,
"data": 
[
{}
]
}
Create ACL Rule

Create a new user defined ACL rule on a site.

PATH PARAMETERS
siteId
required
	
string <uuid>
REQUEST BODY SCHEMA: application/json
required
type
required
	
string
IPV4
MAC
IPV4

enabled
required
	
boolean

name
required
	
string non-empty

ACL rule name


description	
string

ACL rule description


action
required
	
string
Enum: "ALLOW" "BLOCK"

ACL rule action


enforcingDeviceFilter	
object (ACL rule device filter)

IDs of the Switch-capable devices used to enforce the ACL rule. When null, the rule will be provisioned to all switches on the site.


index	
integer <int32> >= 0
Deprecated

ACL rule index. This property is deprecated and has no effect. Use the dedicated ACL rule reordering endpoint.


sourceFilter	
object

Traffic source filter


destinationFilter	
object

Traffic destination filter


protocolFilter	
Array of strings [ 1 .. 2147483647 ] items unique
Items Enum: "TCP" "UDP"

Protocols this ACL rule will be applied to. When null, the rule will be applied to all protocols.

Responses
201

Created

POST
/v1/sites/{siteId}/acl-rules
Request samples
Payload
Example
IPV4
MAC
IPV4
Copy
Expand allCollapse all
{
"type": "IPV4",
"enabled": true,
"name": "string",
"description": "string",
"action": "ALLOW|BLOCK",
"enforcingDeviceFilter": 
{
"type": "string"
},
"index": 0,
"sourceFilter": 
{
"type": "string"
},
"destinationFilter": 
{
"type": "string"
},
"protocolFilter": 
[
"TCP"
]
}
Response samples
201
Example
IPV4
MAC
IPV4
Copy
Expand allCollapse all
{
"type": "IPV4",
"id": "497f6eca-6276-4993-bfeb-53cbbbba6f08",
"enabled": true,
"name": "string",
"description": "string",
"action": "ALLOW|BLOCK",
"enforcingDeviceFilter": 
{
"type": "string"
},
"index": 0,
"sourceFilter": null,
"destinationFilter": null,
"metadata": 
{
"origin": "string"
},
"protocolFilter": 
[
"TCP"
]
}
Switching

Endpoints for managing switching features like Switch Stacking and LAG.

List Switch Stacks

Retrieve a paginated list of all Switch Stacks on a site.

Filterable properties (click to expand)
PATH PARAMETERS
siteId
required
	
string <uuid>
QUERY PARAMETERS
offset	
integer <int32> >= 0
Default: 0

limit	
integer <int32> [ 0 .. 200 ]
Default: 25

filter	
string
Responses
200

OK

GET
/v1/sites/{siteId}/switching/switch-stacks
Response samples
200
Copy
Expand allCollapse all
{
"offset": 0,
"limit": 25,
"count": 10,
"totalCount": 1000,
"data": 
[
{}
]
}
Get Switch Stack

Retrieve Switch Stack details.

PATH PARAMETERS
switchStackId
required
	
string <uuid>

siteId
required
	
string <uuid>
Responses
200

OK

GET
/v1/sites/{siteId}/switching/switch-stacks/{switchStackId}
Response samples
200
Copy
Expand allCollapse all
{
"id": "497f6eca-6276-4993-bfeb-53cbbbba6f08",
"deviceId": "4de4adb9-21ee-47e3-aeb4-8cf8ed6c109a",
"name": "string",
"units": 
[
{},
{}
],
"lags": 
[
{}
],
"metadata": 
{
"origin": "string"
}
}
List MC-LAG Domains

Retrieve a paginated list of all MC-LAG Domains on a site.

Filterable properties (click to expand)
PATH PARAMETERS
siteId
required
	
string <uuid>
QUERY PARAMETERS
offset	
integer <int32> >= 0
Default: 0

limit	
integer <int32> [ 0 .. 200 ]
Default: 25

filter	
string
Responses
200

OK

GET
/v1/sites/{siteId}/switching/mc-lag-domains
Response samples
200
Copy
Expand allCollapse all
{
"offset": 0,
"limit": 25,
"count": 10,
"totalCount": 1000,
"data": 
[
{}
]
}
Get MC-LAG Domain

Retrieve MC-LAG Domain details.

PATH PARAMETERS
mcLagDomainId
required
	
string <uuid>

siteId
required
	
string <uuid>
Responses
200

OK

GET
/v1/sites/{siteId}/switching/mc-lag-domains/{mcLagDomainId}
Response samples
200
Copy
Expand allCollapse all
{
"id": "497f6eca-6276-4993-bfeb-53cbbbba6f08",
"name": "string",
"peers": 
[
{}
],
"lags": 
[
{}
],
"metadata": 
{
"origin": "string"
}
}
List LAGs

Retrieve a paginated list of all LAGs (Link Aggregation Groups) on a site.

Filterable properties (click to expand)
PATH PARAMETERS
siteId
required
	
string <uuid>
QUERY PARAMETERS
offset	
integer <int32> >= 0
Default: 0

limit	
integer <int32> [ 0 .. 200 ]
Default: 25

filter	
string
Responses
200

OK

GET
/v1/sites/{siteId}/switching/lags
Response samples
200
Copy
Expand allCollapse all
{
"offset": 0,
"limit": 25,
"count": 10,
"totalCount": 1000,
"data": 
[
{}
]
}
Get LAG Details

Retrieve LAG details.

PATH PARAMETERS
lagId
required
	
string <uuid>

siteId
required
	
string <uuid>
Responses
200

OK

GET
/v1/sites/{siteId}/switching/lags/{lagId}
Response samples
200
Example
LOCAL
SWITCH_STACK
MULTI_CHASSIS
LOCAL
Copy
Expand allCollapse all
{
"type": "LOCAL",
"id": "497f6eca-6276-4993-bfeb-53cbbbba6f08",
"metadata": 
{
"origin": "string"
},
"members": 
[
{}
]
}
DNS Policies

Endpoints for managing DNS Policies within a site.

Get DNS Policy

Retrieve specific DNS policy.

PATH PARAMETERS
dnsPolicyId
required
	
string <uuid>

siteId
required
	
string <uuid>
Responses
200

OK

GET
/v1/sites/{siteId}/dns/policies/{dnsPolicyId}
Response samples
200
Example
A_RECORD
AAAA_RECORD
CNAME_RECORD
MX_RECORD
TXT_RECORD
SRV_RECORD
FORWARD_DOMAIN
A_RECORD
Copy
Expand allCollapse all
{
"type": "A_RECORD",
"id": "497f6eca-6276-4993-bfeb-53cbbbba6f08",
"enabled": true,
"metadata": 
{
"origin": "string"
},
"domain": "example.com",
"ipv4Address": "192.168.1.10",
"ttlSeconds": 14400
}
Update DNS Policy

Update an existing DNS policy on a site.

PATH PARAMETERS
dnsPolicyId
required
	
string <uuid>

siteId
required
	
string <uuid>
REQUEST BODY SCHEMA: application/json
required
type
required
	
string
A_RECORD
AAAA_RECORD
CNAME_RECORD
MX_RECORD
TXT_RECORD
SRV_RECORD
FORWARD_DOMAIN
A_RECORD

enabled
required
	
boolean

domain
required
	
string [ 1 .. 127 ] characters

ipv4Address
required
	
string

ttlSeconds
required
	
integer <int32> [ 0 .. 86400 ]

Time to live in seconds.

Responses
200

OK

PUT
/v1/sites/{siteId}/dns/policies/{dnsPolicyId}
Request samples
Payload
Example
A_RECORD
AAAA_RECORD
CNAME_RECORD
MX_RECORD
TXT_RECORD
SRV_RECORD
FORWARD_DOMAIN
A_RECORD
Copy
{
"type": "A_RECORD",
"enabled": true,
"domain": "example.com",
"ipv4Address": "192.168.1.10",
"ttlSeconds": 14400
}
Response samples
200
Example
A_RECORD
AAAA_RECORD
CNAME_RECORD
MX_RECORD
TXT_RECORD
SRV_RECORD
FORWARD_DOMAIN
A_RECORD
Copy
Expand allCollapse all
{
"type": "A_RECORD",
"id": "497f6eca-6276-4993-bfeb-53cbbbba6f08",
"enabled": true,
"metadata": 
{
"origin": "string"
},
"domain": "example.com",
"ipv4Address": "192.168.1.10",
"ttlSeconds": 14400
}
Delete DNS Policy

Delete an existing DNS policy on a site.

PATH PARAMETERS
dnsPolicyId
required
	
string <uuid>

siteId
required
	
string <uuid>
Responses
200

OK

DELETE
/v1/sites/{siteId}/dns/policies/{dnsPolicyId}
List DNS Policies

Retrieve a paginated list of all DNS policies on a site.

Filterable properties (click to expand)
PATH PARAMETERS
siteId
required
	
string <uuid>
QUERY PARAMETERS
offset	
integer <int32> >= 0
Default: 0

limit	
integer <int32> [ 0 .. 200 ]
Default: 25

filter	
string
Responses
200

OK

GET
/v1/sites/{siteId}/dns/policies
Response samples
200
Copy
Expand allCollapse all
{
"offset": 0,
"limit": 25,
"count": 10,
"totalCount": 1000,
"data": 
[
{}
]
}
Create DNS Policy

Create a new DNS policy on a site.

PATH PARAMETERS
siteId
required
	
string <uuid>
REQUEST BODY SCHEMA: application/json
required
type
required
	
string
A_RECORD
AAAA_RECORD
CNAME_RECORD
MX_RECORD
TXT_RECORD
SRV_RECORD
FORWARD_DOMAIN
A_RECORD

enabled
required
	
boolean

domain
required
	
string [ 1 .. 127 ] characters

ipv4Address
required
	
string

ttlSeconds
required
	
integer <int32> [ 0 .. 86400 ]

Time to live in seconds.

Responses
201

Created

POST
/v1/sites/{siteId}/dns/policies
Request samples
Payload
Example
A_RECORD
AAAA_RECORD
CNAME_RECORD
MX_RECORD
TXT_RECORD
SRV_RECORD
FORWARD_DOMAIN
A_RECORD
Copy
{
"type": "A_RECORD",
"enabled": true,
"domain": "example.com",
"ipv4Address": "192.168.1.10",
"ttlSeconds": 14400
}
Response samples
201
Example
A_RECORD
AAAA_RECORD
CNAME_RECORD
MX_RECORD
TXT_RECORD
SRV_RECORD
FORWARD_DOMAIN
A_RECORD
Copy
Expand allCollapse all
{
"type": "A_RECORD",
"id": "497f6eca-6276-4993-bfeb-53cbbbba6f08",
"enabled": true,
"metadata": 
{
"origin": "string"
},
"domain": "example.com",
"ipv4Address": "192.168.1.10",
"ttlSeconds": 14400
}
Traffic Matching Lists

Endpoints for managing port and IP address lists used across firewall policy configurations.

Get Traffic Matching List

Get an exist traffic matching list on a site.

PATH PARAMETERS
trafficMatchingListId
required
	
string <uuid>

siteId
required
	
string <uuid>
Responses
200

OK

GET
/v1/sites/{siteId}/traffic-matching-lists/{trafficMatchingListId}
Response samples
200
Example
PORTS
IPV4_ADDRESSES
IPV6_ADDRESSES
PORTS
Copy
Expand allCollapse all
{
"type": "PORTS",
"id": "ffcdb32c-6278-4364-8947-df4f77118df8",
"name": "Allowed port list|Protected IP list",
"items": 
[
{}
]
}
Update Traffic Matching List

Update an exist traffic matching list on a site.

PATH PARAMETERS
trafficMatchingListId
required
	
string <uuid>

siteId
required
	
string <uuid>
REQUEST BODY SCHEMA: application/json
required
type
required
	
string
PORTS
IPV4_ADDRESSES
IPV6_ADDRESSES
PORTS

name
required
	
string non-empty

items
required
	
Array of objects (Port matching) non-empty
Responses
200

OK

PUT
/v1/sites/{siteId}/traffic-matching-lists/{trafficMatchingListId}
Request samples
Payload
Example
PORTS
IPV4_ADDRESSES
IPV6_ADDRESSES
PORTS
Copy
Expand allCollapse all
{
"type": "PORTS",
"name": "Allowed port list|Protected IP list",
"items": 
[
{}
]
}
Response samples
200
Example
PORTS
IPV4_ADDRESSES
IPV6_ADDRESSES
PORTS
Copy
Expand allCollapse all
{
"type": "PORTS",
"id": "ffcdb32c-6278-4364-8947-df4f77118df8",
"name": "Allowed port list|Protected IP list",
"items": 
[
{}
]
}
Delete Traffic Matching List

Delete an exist traffic matching list on a site.

PATH PARAMETERS
trafficMatchingListId
required
	
string <uuid>

siteId
required
	
string <uuid>
Responses
200

OK

DELETE
/v1/sites/{siteId}/traffic-matching-lists/{trafficMatchingListId}
List Traffic Matching Lists

Retrieve all traffic matching lists on a site.

Filterable properties (click to expand)
PATH PARAMETERS
siteId
required
	
string <uuid>
QUERY PARAMETERS
offset	
integer <int32> >= 0
Default: 0

limit	
integer <int32> [ 0 .. 200 ]
Default: 25

filter	
string
Responses
200

OK

GET
/v1/sites/{siteId}/traffic-matching-lists
Response samples
200
Copy
Expand allCollapse all
{
"offset": 0,
"limit": 25,
"count": 10,
"totalCount": 1000,
"data": 
[
{}
]
}
Create Traffic Matching List

Create a new traffic matching list on a site.

PATH PARAMETERS
siteId
required
	
string <uuid>
REQUEST BODY SCHEMA: application/json
required
type
required
	
string
PORTS
IPV4_ADDRESSES
IPV6_ADDRESSES
PORTS

name
required
	
string non-empty

items
required
	
Array of objects (Port matching) non-empty
Responses
201

Created

POST
/v1/sites/{siteId}/traffic-matching-lists
Request samples
Payload
Example
PORTS
IPV4_ADDRESSES
IPV6_ADDRESSES
PORTS
Copy
Expand allCollapse all
{
"type": "PORTS",
"name": "Allowed port list|Protected IP list",
"items": 
[
{}
]
}
Response samples
201
Example
PORTS
IPV4_ADDRESSES
IPV6_ADDRESSES
PORTS
Copy
Expand allCollapse all
{
"type": "PORTS",
"id": "ffcdb32c-6278-4364-8947-df4f77118df8",
"name": "Allowed port list|Protected IP list",
"items": 
[
{}
]
}
Supporting Resources

Contains read-only reference endpoints used to retrieve supporting data such as WAN interfaces, DPI categories, country codes, RADIUS profiles, and device tags.

List WAN Interfaces

Returns available WAN interface definitions for a given site, including identifiers and names. Useful for network and NAT configuration.

PATH PARAMETERS
siteId
required
	
string <uuid>
QUERY PARAMETERS
offset	
integer <int32> >= 0
Default: 0

limit	
integer <int32> [ 0 .. 200 ]
Default: 25
Responses
200

OK

GET
/v1/sites/{siteId}/wans
Response samples
200
Copy
Expand allCollapse all
{
"offset": 0,
"limit": 25,
"count": 10,
"totalCount": 1000,
"data": 
[
{}
]
}
List Site-To-Site VPN Tunnels

Retrieve a paginated list of all site-to-site VPN tunnels on a site.

Filterable properties (click to expand)
PATH PARAMETERS
siteId
required
	
string <uuid>
QUERY PARAMETERS
offset	
integer <int32> >= 0
Default: 0

limit	
integer <int32> [ 0 .. 200 ]
Default: 25

filter	
string
Responses
200

OK

GET
/v1/sites/{siteId}/vpn/site-to-site-tunnels
Response samples
200
Copy
Expand allCollapse all
{
"offset": 0,
"limit": 25,
"count": 10,
"totalCount": 1000,
"data": 
[
{}
]
}
List VPN Servers

Retrieve a paginated list of all VPN servers on a site.

Filterable properties (click to expand)
PATH PARAMETERS
siteId
required
	
string <uuid>
QUERY PARAMETERS
offset	
integer <int32> >= 0
Default: 0

limit	
integer <int32> [ 0 .. 200 ]
Default: 25

filter	
string
Responses
200

OK

GET
/v1/sites/{siteId}/vpn/servers
Response samples
200
Copy
Expand allCollapse all
{
"offset": 0,
"limit": 25,
"count": 10,
"totalCount": 1000,
"data": 
[
{}
]
}
List Radius Profiles

Returns available RADIUS authentication profiles, including configuration origin metadata.

Filterable properties (click to expand)
PATH PARAMETERS
siteId
required
	
string <uuid>
QUERY PARAMETERS
offset	
integer <int32> >= 0
Default: 0

limit	
integer <int32> [ 0 .. 200 ]
Default: 25

filter	
string
Responses
200

OK

GET
/v1/sites/{siteId}/radius/profiles
Response samples
200
Copy
Expand allCollapse all
{
"offset": 0,
"limit": 25,
"count": 10,
"totalCount": 1000,
"data": 
[
{}
]
}
List Device Tags

Returns all device tags defined within a site, which can be used for WiFi Broadcast assignments.

Filterable properties (click to expand)
PATH PARAMETERS
siteId
required
	
string <uuid>
QUERY PARAMETERS
offset	
integer <int32> >= 0
Default: 0

limit	
integer <int32> [ 0 .. 200 ]
Default: 25

filter	
object (FilterExpression)
Responses
200

OK

GET
/v1/sites/{siteId}/device-tags
Response samples
200
Copy
Expand allCollapse all
{
"offset": 0,
"limit": 25,
"count": 10,
"totalCount": 1000,
"data": 
[
{}
]
}
List DPI Application Categories

Returns predefined Deep Packet Inspection (DPI) application categories used for traffic identification and filtering.

Filterable properties (click to expand)
QUERY PARAMETERS
offset	
integer <int32> >= 0
Default: 0

limit	
integer <int32> [ 0 .. 200 ]
Default: 25

filter	
string
Responses
200

OK

GET
/v1/dpi/categories
Response samples
200
Copy
Expand allCollapse all
{
"offset": 0,
"limit": 25,
"count": 10,
"totalCount": 1000,
"data": 
[
{}
]
}
List DPI Applications

Lists DPI-recognized applications grouped under categories. Useful for firewall or traffic analytics integration.

Filterable properties (click to expand)
QUERY PARAMETERS
offset	
integer <int32> >= 0
Default: 0

limit	
integer <int32> [ 0 .. 200 ]
Default: 25

filter	
string
Responses
200

OK

GET
/v1/dpi/applications
Response samples
200
Copy
Expand allCollapse all
{
"offset": 0,
"limit": 25,
"count": 10,
"totalCount": 1000,
"data": 
[
{}
]
}
List Countries

Returns ISO-standard country codes and names, used for region-based configuration or regulatory compliance.

Filterable properties (click to expand)
QUERY PARAMETERS
offset	
integer <int32> >= 0
Default: 0

limit	
integer <int32> [ 0 .. 200 ]
Default: 25

filter	
string
Responses
200

OK

GET
/v1/countries
Response samples
200
Copy
Expand allCollapse all
{
"offset": 0,
"limit": 25,
"count": 10,
"totalCount": 1000,
"data": 
[
{}
]
}```
