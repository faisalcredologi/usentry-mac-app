import Foundation

// MARK: - Models

struct UniFiDPIApplication: Decodable { let id: Int; let name: String }

struct UniFiAppUsage: Identifiable, Equatable {
    let id: String
    let name: String
    let received: Double
    let transmitted: Double
    let clients: Int
}

struct UniFiClientUsage: Identifiable, Equatable {
    let id: String
    let name: String
    let received: Double
    let transmitted: Double
}

struct UniFiTrafficSummary: Equatable {
    var downloadBytes: Double
    var uploadBytes: Double
    var topApps: [UniFiAppUsage]
    var topClients: [UniFiClientUsage]
}

struct UniFiHealth: Equatable {
    var downloadBps: Double
    var uploadBps: Double
    var latencyMs: Double?
    var uptimeSec: Double?
    var wanIP: String?
}

struct UniFiSpeedtest: Identifiable, Equatable {
    let id: String
    let time: Date?
    let downloadMbps: Double?
    let uploadMbps: Double?
    let latencyMs: Double?
    let network: String?
}

// MARK: - Parser

enum UniFiTrafficParser {
    /// `/v2/api/site/{site}/traffic?start&end` plus the DPI application-name table.
    static func summary(_ root: [String: Any], apps: [Int: String]) -> UniFiTrafficSummary {
        let totals = root["total_usage_by_app"] as? [[String: Any]] ?? []
        var download: Double = 0
        var upload: Double = 0
        var appUsage: [UniFiAppUsage] = []
        for entry in totals {
            let received = (entry["bytes_received"] as? Double) ?? 0
            let transmitted = (entry["bytes_transmitted"] as? Double) ?? 0
            download += received
            upload += transmitted
            let appID = (entry["application"] as? Int) ?? (entry["application"] as? NSNumber)?.intValue ?? 0
            appUsage.append(
                UniFiAppUsage(
                    id: String(appID), name: apps[appID] ?? "App \(appID)", received: received, transmitted: transmitted,
                    clients: (entry["client_count"] as? NSNumber)?.intValue ?? (entry["client_count"] as? Int) ?? 0))
        }
        appUsage.sort { ($0.received + $0.transmitted) > ($1.received + $1.transmitted) }

        let clientEntries = root["client_usage_by_app"] as? [[String: Any]] ?? []
        var clients: [UniFiClientUsage] = []
        for entry in clientEntries {
            let client = entry["client"] as? [String: Any] ?? [:]
            let usages = entry["usage_by_app"] as? [[String: Any]] ?? []
            let received = usages.reduce(0.0) { $0 + (($1["bytes_received"] as? Double) ?? 0) }
            let transmitted = usages.reduce(0.0) { $0 + (($1["bytes_transmitted"] as? Double) ?? 0) }
            let mac = (client["mac"] as? String) ?? ""
            clients.append(
                UniFiClientUsage(
                    id: mac.isEmpty ? UUID().uuidString : mac, name: (client["name"] as? String) ?? (mac.isEmpty ? "Client" : mac),
                    received: received, transmitted: transmitted))
        }
        clients.sort { ($0.received + $0.transmitted) > ($1.received + $1.transmitted) }
        return UniFiTrafficSummary(
            downloadBytes: download, uploadBytes: upload, topApps: Array(appUsage.prefix(12)),
            topClients: Array(clients.prefix(12)))
    }

    /// `/api/s/{site}/stat/health` — live WAN rates, latency, uptime.
    static func health(_ root: [String: Any]) -> UniFiHealth? {
        let subsystems = root["data"] as? [[String: Any]] ?? []
        guard let wan = subsystems.first(where: { ($0["subsystem"] as? String) == "wan" }) else { return nil }
        let www = subsystems.first(where: { ($0["subsystem"] as? String) == "www" })
        return UniFiHealth(
            downloadBps: (wan["rx_bytes-r"] as? Double) ?? 0, uploadBps: (wan["tx_bytes-r"] as? Double) ?? 0,
            latencyMs: www?["latency"] as? Double, uptimeSec: www?["uptime"] as? Double, wanIP: nil)
    }

    /// `/v2/api/site/{site}/speedtest`.
    static func speedtests(_ root: [String: Any]) -> [UniFiSpeedtest] {
        let rows = root["data"] as? [[String: Any]] ?? []
        let tests: [UniFiSpeedtest] = rows.map { row in
            var when: Date?
            if let ms = row["time"] as? Double { when = Date(timeIntervalSince1970: ms / 1000) }
            return UniFiSpeedtest(
                id: (row["id"] as? String) ?? UUID().uuidString, time: when,
                downloadMbps: row["download_mbps"] as? Double, uploadMbps: row["upload_mbps"] as? Double,
                latencyMs: row["latency_ms"] as? Double, network: row["wan_networkgroup"] as? String)
        }
        return tests.sorted { ($0.time ?? .distantPast) > ($1.time ?? .distantPast) }
    }
}

// MARK: - Client

extension UniFiClient {
    /// GET a JSON object from the console's classic / v2 API under `…/proxy/network/`.
    /// `path` is relative to that root, e.g. `api/s/default/stat/health`.
    func networkJSON(_ path: String, query: [URLQueryItem] = []) async throws -> [String: Any] {
        var url = base.deletingLastPathComponent().appending(path: path)
        if !query.isEmpty { url.append(queryItems: query) }
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue(key, forHTTPHeaderField: "X-API-Key")
        let (data, response) = try await send(request)
        guard (200..<300).contains(response.statusCode) else {
            throw UniFiError(message: "UniFi returned HTTP \(response.statusCode) for \(path)")
        }
        guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw UniFiError(message: "Unexpected response for \(path).")
        }
        return object
    }
}
