import Foundation

/// Page envelope returned by the UniFi integration API (`offset/limit/count/totalCount/data`).
struct UniFiPage<T: Decodable>: Decodable {
    let offset: Int?
    let limit: Int?
    let count: Int?
    let totalCount: Int?
    let data: [T]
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
    let id: String
    let name: String?
    let type: String?
    let connectedAt: String?
    let ipAddress: String?
    let macAddress: String?
    let uplinkDeviceId: String?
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
    let id: String
    let name: String
    let index: Int
    let enabled: Bool
    let action: Action
    let source: ZoneRef?
    let destination: ZoneRef?
    let loggingEnabled: Bool?
    let reportFlowEnabled: Bool?
}

struct UniFiFirewallZone: Decodable, Identifiable, Equatable {
    let id: String
    let name: String
    let networkIds: [String]
}
