import Foundation

/// Page envelope returned by the UniFi integration API (`offset/limit/count/totalCount/data`).
struct UniFiPage<T: Decodable>: Decodable {
    let offset: Int?
    let limit: Int?
    let count: Int?
    let totalCount: Int?
    let data: [T]

    init(offset: Int? = nil, limit: Int? = nil, count: Int? = nil, totalCount: Int? = nil, data: [T] = []) {
        self.offset = offset
        self.limit = limit
        self.count = count
        self.totalCount = totalCount
        self.data = data
    }

    private enum Keys: String, CodingKey { case offset, limit, count, totalCount, data }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: Keys.self)
        offset = try c.decodeIfPresent(Int.self, forKey: .offset)
        limit = try c.decodeIfPresent(Int.self, forKey: .limit)
        count = try c.decodeIfPresent(Int.self, forKey: .count)
        totalCount = try c.decodeIfPresent(Int.self, forKey: .totalCount)
        data = try c.decodeIfPresent([T].self, forKey: .data) ?? []
    }
}

struct UniFiSite: Decodable, Identifiable, Equatable {
    let id: String
    let name: String
    let internalReference: String?
}

struct UniFiWAN: Decodable, Identifiable, Equatable {
    let id: String
    let name: String
}

struct UniFiDevice: Decodable, Identifiable, Equatable {
    let id: String
    let name: String
    let model: String
    let macAddress: String?
    let ipAddress: String?
    let state: String?
    let firmwareVersion: String?
    let features: [String]?
    let interfaces: [String]?
}

struct UniFiClientInfo: Decodable, Identifiable, Equatable {
    /// The API omits `id` for some clients (Teleport VPN peers), so it is optional and a stable key is derived.
    let clientID: String?
    let name: String?
    let type: String?
    let connectedAt: String?
    let ipAddress: String?
    let macAddress: String?
    let uplinkDeviceId: String?

    enum CodingKeys: String, CodingKey {
        case clientID = "id", name, type, connectedAt, ipAddress, macAddress, uplinkDeviceId
    }

    var id: String { clientID ?? [type, name, ipAddress, macAddress].compactMap { $0 }.joined(separator: "|") }
}

struct UniFiNetwork: Decodable, Identifiable, Equatable {
    let id: String
    let name: String
    let enabled: Bool?
    let vlanId: Int?
    let management: String?
    let zoneId: String?
    let isDefault: Bool?

    enum CodingKeys: String, CodingKey {
        case id, name, enabled, vlanId, management, zoneId
        case isDefault = "default"
    }
}

struct UniFiWiFiBroadcast: Decodable, Identifiable, Equatable {
    struct Security: Decodable, Equatable { let type: String? }
    let id: String
    let name: String
    let type: String?
    let enabled: Bool?
    let securityConfiguration: Security?
    let broadcastingFrequenciesGHz: [Double]?
}

struct UniFiFirewallPolicy: Decodable, Identifiable, Equatable {
    struct Action: Decodable, Equatable { let type: String? }
    struct ZoneRef: Decodable, Equatable { let zoneId: String? }
    struct Metadata: Decodable, Equatable {
        let origin: String?
        let configurable: Bool?
    }
    let id: String
    let name: String
    let index: Int
    let enabled: Bool
    let action: Action
    let source: ZoneRef?
    let destination: ZoneRef?
    let loggingEnabled: Bool?
    let reportFlowEnabled: Bool?
    let metadata: Metadata?

    /// Only policies a person made can be changed through the API; system-defined and derived ones are refused.
    var isUserDefined: Bool { metadata?.origin == "USER_DEFINED" }
    /// Whether logging and report-flow can be PATCHed.
    var isConfigurable: Bool { metadata?.configurable == true }
}

struct UniFiFirewallZone: Decodable, Identifiable, Equatable {
    let id: String
    let name: String
    let networkIds: [String]
}

/// `GET /v1/sites/{siteId}/devices/{deviceId}` — the device list item carries a subset of these.
struct UniFiDeviceDetail: Decodable, Equatable {
    let id: String
    let name: String?
    let model: String?
    let macAddress: String?
    let ipAddress: String?
    let state: String?
    let firmwareVersion: String?
    let firmwareUpdatable: Bool?
    let adoptedAt: String?
    let provisionedAt: String?
    let supported: Bool?
}

/// `GET /v1/sites/{siteId}/devices/{deviceId}/statistics/latest`.
struct UniFiDeviceStatistics: Decodable, Equatable {
    struct Uplink: Decodable, Equatable {
        let txRateBps: Int64?
        let rxRateBps: Int64?
    }
    let uptimeSec: Int64?
    let lastHeartbeatAt: String?
    let cpuUtilizationPct: Double?
    let memoryUtilizationPct: Double?
    let loadAverage1Min: Double?
    let loadAverage5Min: Double?
    let loadAverage15Min: Double?
    let uplink: Uplink?
}
