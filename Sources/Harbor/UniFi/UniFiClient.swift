import Foundation

struct UniFiError: LocalizedError, Equatable {
    let message: String
    var errorDescription: String? { message }
}

/// Client for the local UniFi Network integration API (`X-API-Key`).
/// Base is the console's integration root, e.g.
/// `https://192.168.1.1/proxy/network/integration` — paths are relative to it (`v1/sites`).
struct UniFiClient: Sendable {
    typealias Transport = @Sendable (URLRequest) async throws -> (Data, HTTPURLResponse)

    let base: URL
    let key: String
    let send: Transport

    init(base: URL, key: String, send: @escaping Transport) {
        self.base = base
        self.key = key
        self.send = send
    }

    func get(_ path: String, query: [URLQueryItem] = []) async throws -> Data {
        var url = base.appending(path: path)
        if !query.isEmpty { url.append(queryItems: query) }
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue(key, forHTTPHeaderField: "X-API-Key")
        let (data, response) = try await send(request)
        guard (200..<300).contains(response.statusCode) else {
            throw UniFiError(message: "UniFi returned HTTP \(response.statusCode) for \(path)")
        }
        return data
    }
}
