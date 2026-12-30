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
        case acl = "ACL Rules"
        case dns = "DNS"
        case traffic = "Traffic Lists"
        case hotspot = "Hotspot"
        case vpn = "VPN"
        case activity = "Traffic"
        case assistant = "Assistant"
        var id: String { rawValue }

        var symbol: String {
            switch self {
            case .overview: return "gauge.with.dots.needle.67percent"
            case .devices: return "network"
            case .clients: return "laptopcomputer"
            case .networks: return "wifi"
            case .firewall: return "shield.lefthalf.filled"
            case .acl: return "list.bullet.rectangle"
            case .dns: return "globe.badge.chevron.backward"
            case .traffic: return "square.stack.3d.down.right"
            case .hotspot: return "ticket"
            case .vpn: return "lock.shield"
            case .activity: return "chart.xyaxis.line"
            case .assistant: return "sparkles"
            }
        }

        var blurb: String {
            switch self {
            case .overview: return "Your network at a glance"
            case .devices: return "Adopted UniFi devices"
            case .clients: return "Connected clients"
            case .networks: return "Networks, VLANs and Wi-Fi"
            case .firewall: return "Policies and zones"
            case .acl: return "Device access control rules"
            case .dns: return "Local DNS policies"
            case .traffic: return "Reusable traffic matching lists"
            case .hotspot: return "Vouchers and guest devices"
            case .vpn: return "VPN servers and site-to-site tunnels"
            case .activity: return "Internet activity, live throughput, speed tests"
            case .assistant: return "Ask a model, review a change, apply it"
            }
        }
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
    // Sections whose item schema the API docs leave undocumented — stored as loose records.
    private(set) var aclRules: [UniFiRecord] = []
    private(set) var dnsPolicies: [UniFiRecord] = []
    private(set) var trafficLists: [UniFiRecord] = []
    private(set) var vouchers: [UniFiRecord] = []
    private(set) var guests: [UniFiRecord] = []
    private(set) var pendingDevices: [UniFiRecord] = []
    private(set) var deviceTags: [UniFiRecord] = []
    private(set) var radiusProfiles: [UniFiRecord] = []
    private(set) var vpnServers: [UniFiRecord] = []
    private(set) var vpnTunnels: [UniFiRecord] = []
    // Traffic (classic/v2 API): 24h DPI usage, live health, speed tests, DPI app names.
    private(set) var traffic: UniFiTrafficSummary?
    private(set) var health: UniFiHealth?
    private(set) var speedtests: [UniFiSpeedtest] = []
    private(set) var dpiApps: [Int: String] = [:]

    private(set) var loading = false
    private(set) var error: String?
    private(set) var refreshed: Date?
    private(set) var onlineDevices = 0
    private(set) var enabledPolicies = 0
    private(set) var writing = false
    private(set) var writeError: String?

    let client: UniFiClient

    init(client: UniFiClient) { self.client = client }

    // MARK: - Details

    /// Detail plus the latest statistics for a device.
    func deviceDetail(_ device: UniFiDevice) async throws -> (UniFiDeviceDetail, UniFiDeviceStatistics?) {
        guard let site else { throw UniFiError(message: "No site loaded.") }
        let detail: UniFiDeviceDetail = try await client.value("v1/sites/\(site.id)/devices/\(device.id)")
        let stats: UniFiDeviceStatistics? = try? await client.value(
            "v1/sites/\(site.id)/devices/\(device.id)/statistics/latest")
        return (detail, stats)
    }

    /// Detail for one client; falls back to the list entry if the console has no id for it (Teleport peers).
    func clientDetail(_ clientInfo: UniFiClientInfo) async throws -> UniFiClientInfo {
        guard let site, let id = clientInfo.clientID else { return clientInfo }
        return try await client.value("v1/sites/\(site.id)/clients/\(id)")
    }

    // MARK: - Writes

    /// Turns a firewall policy on or off. Only user-defined policies can be changed: the console refuses
    /// PUT for system-defined and derived ones, so no request is sent for those.
    @discardableResult
    func setPolicyEnabled(_ policy: UniFiFirewallPolicy, enabled: Bool) async -> Bool {
        guard let site else { return false }
        guard policy.isUserDefined else {
            writeError =
                "Firewall policy: “\(policy.name)” is managed by UniFi and cannot be changed through the API."
            return false
        }
        return await write("Firewall policy") {
            let path = "v1/sites/\(site.id)/firewall/policies/\(policy.id)"
            let raw = try await client.get(path)
            guard var object = try JSONSerialization.jsonObject(with: raw) as? [String: Any] else {
                throw UniFiError(message: "Unexpected policy response.")
            }
            // Read-only fields are refused in a PUT body.
            for readOnly in ["id", "index", "metadata"] { object.removeValue(forKey: readOnly) }
            object["enabled"] = enabled
            _ = try await client.put(path, try JSONSerialization.data(withJSONObject: object))
        }
    }

    /// Edits a user-defined policy: full PUT of the live object with the changed fields applied.
    @discardableResult
    func updatePolicy(
        _ policy: UniFiFirewallPolicy, name: String? = nil, actionType: String? = nil, sourceZoneId: String? = nil,
        destinationZoneId: String? = nil, enabled: Bool? = nil, logging: Bool? = nil
    ) async -> Bool {
        guard let site else { return false }
        guard policy.isUserDefined else {
            writeError =
                "Firewall policy: “\(policy.name)” is managed by UniFi and cannot be changed through the API."
            return false
        }
        return await write("Firewall policy") {
            let path = "v1/sites/\(site.id)/firewall/policies/\(policy.id)"
            let raw = try await client.get(path)
            guard var object = try JSONSerialization.jsonObject(with: raw) as? [String: Any] else {
                throw UniFiError(message: "Unexpected policy response.")
            }
            for readOnly in ["id", "index", "metadata"] { object.removeValue(forKey: readOnly) }
            if let name { object["name"] = name }
            if let actionType { object["action"] = ["type": actionType] }
            if let sourceZoneId {
                var source = object["source"] as? [String: Any] ?? [:]
                source["zoneId"] = sourceZoneId
                object["source"] = source
            }
            if let destinationZoneId {
                var destination = object["destination"] as? [String: Any] ?? [:]
                destination["zoneId"] = destinationZoneId
                object["destination"] = destination
            }
            if let enabled { object["enabled"] = enabled }
            if let logging { object["loggingEnabled"] = logging }
            _ = try await client.put(path, try JSONSerialization.data(withJSONObject: object))
        }
    }

    /// Turns logging for a policy on or off (PATCH — accepted for configurable policies).
    @discardableResult
    func setPolicyLogging(_ policy: UniFiFirewallPolicy, enabled: Bool) async -> Bool {
        guard let site else { return false }
        return await write("Firewall logging") {
            _ = try await client.patch(
                "v1/sites/\(site.id)/firewall/policies/\(policy.id)", ["loggingEnabled": enabled])
        }
    }

    /// Creates a firewall policy (POST). The console only lets you edit policies created this way.
    @discardableResult
    func createPolicy(
        name: String, actionType: String, sourceZoneId: String, destinationZoneId: String,
        ipVersion: String = "IPV4_AND_IPV6", logging: Bool = false, enabled: Bool = true
    ) async -> Bool {
        guard let site else { return false }
        return await write("New policy") {
            let body: [String: Any] = [
                "enabled": enabled,
                "name": name,
                "action": ["type": actionType],
                "source": ["zoneId": sourceZoneId],
                "destination": ["zoneId": destinationZoneId],
                "ipProtocolScope": ["ipVersion": ipVersion],
                "loggingEnabled": logging,
                "reportFlowEnabled": false,
            ]
            _ = try await client.perform(
                "POST", "v1/sites/\(site.id)/firewall/policies",
                body: try JSONSerialization.data(withJSONObject: body))
        }
    }

    /// Deletes a firewall policy (DELETE). System-defined and derived policies are refused by the console.
    @discardableResult
    func deletePolicy(_ policy: UniFiFirewallPolicy) async -> Bool {
        guard let site else { return false }
        guard policy.isUserDefined else {
            writeError =
                "Delete policy: “\(policy.name)” is managed by UniFi and cannot be deleted through the API."
            return false
        }
        return await write("Delete policy") {
            _ = try await client.perform("DELETE", "v1/sites/\(site.id)/firewall/policies/\(policy.id)")
        }
    }

    /// Restarts an adopted device (POST .../devices/{deviceId}/actions).
    @discardableResult
    func restartDevice(_ device: UniFiDevice) async -> Bool {
        guard let site else { return false }
        return await write("Restart device") {
            _ = try await client.perform(
                "POST", "v1/sites/\(site.id)/devices/\(device.id)/actions",
                body: try JSONSerialization.data(withJSONObject: ["action": "RESTART"]))
        }
    }

    /// Adopts a pending device by MAC address (POST /v1/sites/{siteId}/devices).
    @discardableResult
    func adoptDevice(macAddress: String) async -> Bool {
        guard let site else { return false }
        return await write("Adopt device") {
            _ = try await client.perform(
                "POST", "v1/sites/\(site.id)/devices",
                body: try JSONSerialization.data(withJSONObject: [
                    "macAddress": macAddress, "ignoreDeviceLimit": false,
                ]))
        }
    }

    private func write(_ name: String, _ body: () async throws -> Void) async -> Bool {
        writing = true
        writeError = nil
        defer { writing = false }
        do {
            try await body()
            await load()
            return true
        } catch {
            writeError = name + ": " + error.localizedDescription
            return false
        }
    }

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
        if let value: [UniFiRecord] = await section("ACL rules", { try await client.getAll("v1/sites/\(siteID)/acl-rules") }) {
            aclRules = value
        }
        if let value: [UniFiRecord] = await section("DNS policies", { try await client.getAll("v1/sites/\(siteID)/dns/policies") }) {
            dnsPolicies = value
        }
        if let value: [UniFiRecord] = await section("Traffic lists", { try await client.getAll("v1/sites/\(siteID)/traffic-matching-lists") }) {
            trafficLists = value
        }
        if let value: [UniFiRecord] = await section("Hotspot vouchers", { try await client.getAll("v1/sites/\(siteID)/hotspot/vouchers") }) {
            vouchers = value
        }
        if let value: [UniFiRecord] = await section("Hotspot guests", { try await client.getAll("v1/sites/\(siteID)/hotspot/guests") }) {
            guests = value
        }
        if let value: [UniFiRecord] = await section("Pending devices", { try await client.getAll("v1/pending-devices") }) {
            pendingDevices = value
        }
        if let value: [UniFiRecord] = await section("Device tags", { try await client.getAll("v1/sites/\(siteID)/device-tags") }) {
            deviceTags = value
        }
        if let value: [UniFiRecord] = await section("RADIUS profiles", { try await client.getAll("v1/sites/\(siteID)/radius/profiles") }) {
            radiusProfiles = value
        }
        if let value: [UniFiRecord] = await section("VPN servers", { try await client.getAll("v1/sites/\(siteID)/vpn/servers") }) {
            vpnServers = value
        }
        if let value: [UniFiRecord] = await section("VPN tunnels", { try await client.getAll("v1/sites/\(siteID)/vpn/site-to-site-tunnels") }) {
            vpnTunnels = value
        }

        if let value: [UniFiDPIApplication] = await section("DPI applications", { try await client.getAll("v1/dpi/applications") }) {
            var map: [Int: String] = [:]
            for app in value { map[app.id] = app.name }
            dpiApps = map
        }
        let slug = (site?.name ?? "default").lowercased()
        do {
            let nowMs = Int(Date().timeIntervalSince1970 * 1000)
            let trafficJSON = try await client.networkJSON(
                "v2/api/site/\(slug)/traffic",
                query: [
                    URLQueryItem(name: "start", value: String(nowMs - 86_400_000)),
                    URLQueryItem(name: "end", value: String(nowMs)),
                ])
            traffic = UniFiTrafficParser.summary(trafficJSON, apps: dpiApps)
        } catch {
            problems.append("Traffic: " + Self.describe(error))
        }
        do {
            let healthJSON = try await client.networkJSON("api/s/\(slug)/stat/health")
            health = UniFiTrafficParser.health(healthJSON)
        } catch {
            problems.append("Health: " + Self.describe(error))
        }
        do {
            let speedJSON = try await client.networkJSON("v2/api/site/\(slug)/speedtest")
            speedtests = UniFiTrafficParser.speedtests(speedJSON)
        } catch {
            problems.append("Speed test: " + Self.describe(error))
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
