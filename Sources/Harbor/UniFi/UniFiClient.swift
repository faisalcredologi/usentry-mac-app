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
        try await perform("GET", path, query: query)
    }

    /// GET and decode.
    func value<T: Decodable>(_ path: String, query: [URLQueryItem] = []) async throws -> T {
        try JSONDecoder().decode(T.self, from: try await get(path, query: query))
    }

    /// PATCH with a partial JSON object (for example `["enabled": false]`).
    @discardableResult
    func patch(_ path: String, _ fields: [String: Any]) async throws -> Data {
        try await perform("PATCH", path, body: try JSONSerialization.data(withJSONObject: fields))
    }

    /// PUT with a complete JSON body. Raw data keeps every field of a round-tripped object.
    @discardableResult
    func put(_ path: String, _ body: Data) async throws -> Data {
        try await perform("PUT", path, body: body)
    }

    @discardableResult
    func perform(_ method: String, _ path: String, body: Data? = nil, query: [URLQueryItem] = []) async throws -> Data {
        var url = base.appending(path: path)
        if !query.isEmpty { url.append(queryItems: query) }
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue(key, forHTTPHeaderField: "X-API-Key")
        if let body {
            request.httpBody = body
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        let (data, response) = try await send(request)
        guard (200..<300).contains(response.statusCode) else {
            let detail = String(data: data, encoding: .utf8)?.prefix(200) ?? ""
            throw UniFiError(
                message: "UniFi returned HTTP \(response.statusCode) for \(method) \(path)"
                    + (detail.isEmpty ? "" : ": \(detail)"))
        }
        return data
    }
}

extension UniFiClient {
    /// Live client for a console address such as `https://192.168.1.1` (port allowed).
    /// The integration API lives under `/proxy/network/integration` on UniFi OS consoles.
    init(address: String, key: String) throws {
        let base = try Self.integrationBase(address)
        let config = URLSessionConfiguration.ephemeral
        config.urlCredentialStorage = nil
        config.httpShouldSetCookies = false
        config.urlCache = nil
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        config.timeoutIntervalForRequest = 10
        config.timeoutIntervalForResource = 18
        let delegate = UniFiTrustDelegate()
        let session = URLSession(configuration: config, delegate: delegate, delegateQueue: nil)
        self.init(base: base, key: key) { request in
            do {
                let (data, response) = try await session.data(for: request)
                guard let http = response as? HTTPURLResponse else {
                    throw UniFiError(message: "The console returned an unexpected response.")
                }
                return (data, http)
            } catch {
                if delegate.refused { throw UniFiError(message: Self.certificateMessage) }
                throw error
            }
        }
    }

    /// Shown when the console's certificate is not the one trusted earlier.
    static let certificateMessage =
        "The console's certificate is not the one trusted earlier, or it could not be verified. "
        + "Forget the trusted certificate, then connect again."

    /// Validates `https://host[:port]` (no path, no credentials) and appends the integration path.
    static func integrationBase(_ address: String) throws -> URL {
        guard let parts = URLComponents(string: address.trimmingCharacters(in: .whitespacesAndNewlines)) else {
            throw UniFiError(message: "Enter the console address, such as https://192.168.1.1.")
        }
        guard parts.scheme == "https" else {
            throw UniFiError(message: "Use an address that starts with https://.")
        }
        guard let host = parts.host, !host.isEmpty, parts.user == nil, parts.password == nil,
            parts.query == nil, parts.fragment == nil, ["", "/"].contains(parts.path)
        else {
            throw UniFiError(message: "Enter an HTTPS address with no path, such as https://192.168.1.1.")
        }
        if let port = parts.port, !(1...65535).contains(port) {
            throw UniFiError(message: "Enter an HTTPS address with a valid port.")
        }
        var base = parts
        base.path = "/proxy/network/integration"
        guard let url = base.url else {
            throw UniFiError(message: "Enter the console address, such as https://192.168.1.1.")
        }
        return url
    }
}

extension UniFiClient {
    /// Follows `offset`/`limit` (max 200) until `totalCount` is reached, with a page cap as a safety net.
    func getAll<T: Decodable>(_ path: String) async throws -> [T] {
        var items: [T] = []
        var offset = 0
        var pages = 0
        while true {
            let data = try await get(
                path,
                query: [
                    URLQueryItem(name: "limit", value: "200"),
                    URLQueryItem(name: "offset", value: String(offset)),
                ])
            let page = try JSONDecoder().decode(UniFiPage<T>.self, from: data)
            items.append(contentsOf: page.data)
            let before = offset
            offset += page.data.count
            pages += 1
            if page.data.isEmpty || offset <= before || offset >= (page.totalCount ?? items.count) || pages >= 200 {
                break
            }
        }
        return items
    }
}
