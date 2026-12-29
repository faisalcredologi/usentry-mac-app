import Foundation
import Observation

/// Read-only snapshot of a UniFi site, loaded from the local integration API.
@MainActor @Observable final class UniFiStore {
    enum Tab: String, CaseIterable, Identifiable {
        case overview = "Overview"
        case devices = "Devices"
        case clients = "Clients"
        case networks = "Networks & Wi-Fi"
        case firewall = "Firewall"
        var id: String { rawValue }
    }

    private(set) var site: UniFiSite?
    private(set) var wans: [UniFiWAN] = []
    private(set) var devices: [UniFiDevice] = []
    private(set) var clients: [UniFiClientInfo] = []
    private(set) var networks: [UniFiNetwork] = []
    private(set) var wifi: [UniFiWiFiBroadcast] = []
    private(set) var policies: [UniFiFirewallPolicy] = []
    /// The same policies, sorted by index once per load.
    private(set) var policiesByIndex: [UniFiFirewallPolicy] = []
    private(set) var zones: [UniFiFirewallZone] = []

    private(set) var loading = false
    private(set) var error: String?
    private(set) var refreshed: Date?
    private(set) var onlineDevices = 0
    private(set) var enabledPolicies = 0

    let client: UniFiClient

    init(client: UniFiClient) { self.client = client }

    /// Loads the site and every read-only collection.
    /// Each section loads on its own: one bad response never blanks the others, and a failed
    /// section keeps its last good snapshot.
    func load() async {
        loading = true
        error = nil
        defer {
            loading = false
            refreshed = Date()
        }
        let siteID: String
        do {
            let sites: [UniFiSite] = try await client.getAll("v1/sites")
            guard let found = sites.first else {
                throw UniFiError(message: "No UniFi sites found on this console.")
            }
            site = found
            siteID = found.id
        } catch {
            self.error = "Sites: " + Self.describe(error)
            return
        }

        var problems: [String] = []
        func section<T>(_ name: String, _ body: () async throws -> [T]) async -> [T]? {
            do {
                return try await body()
            } catch {
                problems.append(name + ": " + Self.describe(error))
                return nil
            }
        }

        if let value: [UniFiWAN] = await section("WAN", { try await client.getAll("v1/sites/\(siteID)/wans") }) {
            wans = value
        }
        if let value: [UniFiDevice] = await section("Devices", { try await client.getAll("v1/sites/\(siteID)/devices") }) {
            devices = value
        }
        if let value: [UniFiClientInfo] = await section("Clients", { try await client.getAll("v1/sites/\(siteID)/clients") }) {
            clients = value
        }
        if let value: [UniFiNetwork] = await section("Networks", { try await client.getAll("v1/sites/\(siteID)/networks") }) {
            networks = value
        }
        if let value: [UniFiWiFiBroadcast] = await section("Wi-Fi", { try await client.getAll("v1/sites/\(siteID)/wifi/broadcasts") }) {
            wifi = value
        }
        if let value: [UniFiFirewallPolicy] = await section("Firewall policies", { try await client.getAll("v1/sites/\(siteID)/firewall/policies") }) {
            policies = value
        }
        if let value: [UniFiFirewallZone] = await section("Firewall zones", { try await client.getAll("v1/sites/\(siteID)/firewall/zones") }) {
            zones = value
        }

        policiesByIndex = policies.sorted { $0.index < $1.index }
        onlineDevices = devices.filter { $0.state == "ONLINE" }.count
        enabledPolicies = policies.filter(\.enabled).count
        error = problems.isEmpty ? nil : problems.joined(separator: " · ")
    }

    /// A short, specific message for a failed section; `DecodingError`'s own text is only "missing".
    nonisolated static func describe(_ error: Error) -> String {
        guard let decoding = error as? DecodingError else { return error.localizedDescription }
        switch decoding {
        case .keyNotFound(let key, let context):
            let path = context.codingPath.map(\.stringValue).joined(separator: ".")
            return path.isEmpty ? "missing “\(key.stringValue)”" : "missing “\(key.stringValue)” at \(path)"
        case .typeMismatch(_, let context), .valueNotFound(_, let context):
            let path = context.codingPath.map(\.stringValue).joined(separator: ".")
            return "unexpected value at \(path.isEmpty ? "the response" : path)"
        case .dataCorrupted(let context):
            return context.debugDescription
        @unknown default:
            return error.localizedDescription
        }
    }
}
