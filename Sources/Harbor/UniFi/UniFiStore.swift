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
    private(set) var zones: [UniFiFirewallZone] = []

    private(set) var loading = false
    private(set) var error: String?
    private(set) var refreshed: Date?

    let client: UniFiClient

    init(client: UniFiClient) { self.client = client }

    var onlineDevices: Int { devices.filter { $0.state == "ONLINE" }.count }
    var enabledPolicies: Int { policies.filter { $0.enabled }.count }

    /// Loads the site and every read-only collection. Keeps the last good snapshot on error.
    func load() async {
        loading = true
        error = nil
        defer {
            loading = false
            refreshed = Date()
        }
        do {
            let sites: [UniFiSite] = try await client.getAll("v1/sites")
            guard let found = sites.first else {
                throw UniFiError(message: "No UniFi sites found on this console.")
            }
            site = found
            let s = found.id
            wans = try await client.getAll("v1/sites/\(s)/wans")
            devices = try await client.getAll("v1/sites/\(s)/devices")
            clients = try await client.getAll("v1/sites/\(s)/clients")
            networks = try await client.getAll("v1/sites/\(s)/networks")
            wifi = try await client.getAll("v1/sites/\(s)/wifi/broadcasts")
            policies = try await client.getAll("v1/sites/\(s)/firewall/policies")
            zones = try await client.getAll("v1/sites/\(s)/firewall/zones")
        } catch {
            self.error = error.localizedDescription
        }
    }
}
