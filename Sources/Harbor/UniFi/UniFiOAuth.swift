import AppKit
import CryptoKit
import Foundation
import Network
import Security

// MARK: - Credential

/// An OAuth sign-in for a provider: tokens + who is signed in.
struct OAuthCredential: Codable, Equatable {
    var accessToken: String
    var refreshToken: String?
    var expiresAt: Date?
    var accountID: String?
    var label: String?
}

// MARK: - Provider OAuth specs

struct OAuthSpec {
    let authorizeURL: URL
    let tokenURL: URL
    let clientID: String
    let clientSecret: String?
    let scopes: [String]
    let redirectURI: String
    let authorizeParams: [String: String]

    /// The loopback port the callback server listens on.
    var port: UInt16 { URL(string: redirectURI)?.port.map(UInt16.init) ?? 80 }
}

extension AIProvider {
    /// The OAuth app each provider's own CLI uses (public client ids).
    var oauthSpec: OAuthSpec? {
        switch self {
        case .chatgpt:
            return OAuthSpec(
                authorizeURL: URL(string: "https://auth.openai.com/oauth/authorize")!,
                tokenURL: URL(string: "https://auth.openai.com/oauth/token")!,
                clientID: "app_EMoamEEZ73f0CkXaXp7hrann", clientSecret: nil,
                scopes: ["openid", "profile", "email", "offline_access"],
                redirectURI: "http://localhost:1455/auth/callback",
                authorizeParams: ["id_token_add_organizations": "true", "codex_cli_simplified_flow": "true"])
        case .claude:
            return OAuthSpec(
                authorizeURL: URL(string: "https://claude.ai/oauth/authorize")!,
                tokenURL: URL(string: "https://console.anthropic.com/v1/oauth/token")!,
                clientID: "9d1c250a-e61b-44d9-88ed-5944d1962f5e", clientSecret: nil,
                scopes: ["org:create_api_key", "user:profile", "user:inference"],
                redirectURI: "http://localhost:54545/callback",
                authorizeParams: ["code": "true"])
        case .gemini:
            guard let client = OAuthClientConfig.gemini() else { return nil }
            return OAuthSpec(
                authorizeURL: URL(string: "https://accounts.google.com/o/oauth2/v2/auth")!,
                tokenURL: URL(string: "https://oauth2.googleapis.com/token")!,
                clientID: client.id, clientSecret: client.secret,
                scopes: [
                    "https://www.googleapis.com/auth/cloud-platform",
                    "https://www.googleapis.com/auth/userinfo.email",
                    "https://www.googleapis.com/auth/userinfo.profile", "openid",
                ],
                redirectURI: "http://localhost:8085/oauth2callback",
                authorizeParams: ["access_type": "offline", "prompt": "consent"])
        default:
            return nil
        }
    }
}

/// OAuth client credentials that are not shipped in this repo.
enum OAuthClientConfig {
    /// Gemini: from USENTRY_GEMINI_CLIENT_ID / USENTRY_GEMINI_CLIENT_SECRET, or
    /// ~/.config/usentry/gemini-oauth.json ({"client_id": "…", "client_secret": "…"}), or the Gemini CLI
    /// installed on this Mac (its bundled client).
    static func gemini() -> (id: String, secret: String)? {
        let env = ProcessInfo.processInfo.environment
        if let id = env["USENTRY_GEMINI_CLIENT_ID"], let secret = env["USENTRY_GEMINI_CLIENT_SECRET"], !id.isEmpty,
            !secret.isEmpty
        { return (id, secret) }
        let config = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(
            ".config/usentry/gemini-oauth.json")
        if let data = try? Data(contentsOf: config),
            let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let id = object["client_id"] as? String, let secret = object["client_secret"] as? String
        { return (id, secret) }
        return scanGeminiCLI()
    }

    private static func scanGeminiCLI() -> (id: String, secret: String)? {
        let roots = [
            "/opt/homebrew/Cellar/gemini-cli", "/opt/homebrew/lib/node_modules/@google/gemini-cli",
            "/usr/local/lib/node_modules/@google/gemini-cli",
        ]
        for root in roots {
            guard let walker = FileManager.default.enumerator(at: URL(fileURLWithPath: root), includingPropertiesForKeys: nil)
            else { continue }
            for case let url as URL in walker where url.pathExtension == "js" || url.pathExtension == "mjs" {
                let size = (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
                guard size > 10_000, size < 40_000_000 else { continue }
                if let data = try? Data(contentsOf: url, options: .mappedIfSafe) {
                    let text = String(decoding: data, as: UTF8.self)
                    if let pair = pairs(in: text) { return pair }
                }
            }
        }
        return nil
    }

    /// Picks a Google OAuth client id with its secret close by (the CLI bundle also carries unrelated ids).
    static func pairs(in text: String) -> (id: String, secret: String)? {
        guard let idRegex = try? NSRegularExpression(pattern: #"[0-9]+-[a-z0-9]+\.apps\.googleusercontent\.com"#),
            let secretRegex = try? NSRegularExpression(pattern: #"GOCSPX-[A-Za-z0-9_\-]+"#)
        else { return nil }
        let ns = text as NSString
        let full = NSRange(location: 0, length: ns.length)
        let ids = idRegex.matches(in: text, range: full)
        let secrets = secretRegex.matches(in: text, range: full)
        for id in ids {
            guard let secret = secrets.first(where: { abs($0.range.location - id.range.location) < 2000 }) else { continue }
            return (ns.substring(with: id.range), ns.substring(with: secret.range))
        }
        return nil
    }
}

// MARK: - PKCE

struct PKCE {
    let verifier: String
    let challenge: String

    init(verifier: String = PKCE.randomVerifier()) {
        self.verifier = verifier
        challenge = PKCE.challenge(for: verifier)
    }

    static func challenge(for verifier: String) -> String {
        let digest = SHA256.hash(data: Data(verifier.utf8))
        return Data(digest).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    static func randomVerifier() -> String {
        var bytes = [UInt8](repeating: 0, count: 32)
        _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        return Data(bytes).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}

extension OAuthSpec {
    func authorizeURL(pkce: PKCE, state: String) -> URL {
        var components = URLComponents(url: authorizeURL, resolvingAgainstBaseURL: false)!
        var items = [
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "redirect_uri", value: redirectURI),
            URLQueryItem(name: "scope", value: scopes.joined(separator: " ")),
            URLQueryItem(name: "code_challenge", value: pkce.challenge),
            URLQueryItem(name: "code_challenge_method", value: "S256"),
            URLQueryItem(name: "state", value: state),
        ]
        for (key, value) in authorizeParams.sorted(by: { $0.key < $1.key }) {
            items.append(URLQueryItem(name: key, value: value))
        }
        components.queryItems = items
        return components.url!
    }

    func tokenRequest(code: String, pkce: PKCE, state: String) -> URLRequest {
        var form = [
            ("grant_type", "authorization_code"), ("code", code), ("redirect_uri", redirectURI),
            ("client_id", clientID), ("code_verifier", pkce.verifier), ("state", state),
        ]
        if let clientSecret { form.append(("client_secret", clientSecret)) }
        return formRequest(form)
    }

    func refreshRequest(_ refreshToken: String) -> URLRequest {
        var form = [
            ("grant_type", "refresh_token"), ("refresh_token", refreshToken), ("client_id", clientID),
        ]
        if let clientSecret { form.append(("client_secret", clientSecret)) }
        return formRequest(form)
    }

    private func formRequest(_ pairs: [(String, String)]) -> URLRequest {
        var request = URLRequest(url: tokenURL)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        var allowed = CharacterSet.urlQueryAllowed
        allowed.remove(charactersIn: "+&=")
        request.httpBody = Data(
            pairs.map { "\($0.0)=\($0.1.addingPercentEncoding(withAllowedCharacters: allowed) ?? $0.1)" }
                .joined(separator: "&").utf8)
        return request
    }
}

/// Reads a token response (`access_token` etc.) and an optional id_token's account id.
enum OAuthTokenResponse {
    static func credential(from data: Data, provider: AIProvider, previous: OAuthCredential? = nil) throws -> OAuthCredential {
        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
            let access = root["access_token"] as? String
        else { throw AIError(message: "The sign-in response did not include an access token.") }
        var credential = OAuthCredential(accessToken: access)
        credential.refreshToken = (root["refresh_token"] as? String) ?? previous?.refreshToken
        if let expires = root["expires_in"] as? Double { credential.expiresAt = Date().addingTimeInterval(expires) }
        if let account = root["account_id"] as? String { credential.accountID = account }
        if credential.accountID == nil, let idToken = root["id_token"] as? String {
            credential.accountID = accountID(fromIDToken: idToken)
        }
        if credential.accountID == nil { credential.accountID = previous?.accountID }
        credential.label = previous?.label
        return credential
    }

    /// The `chatgpt_account_id` claim inside the id_token (not verified — only for the header).
    static func accountID(fromIDToken token: String) -> String? {
        let parts = token.split(separator: ".")
        guard parts.count > 1 else { return nil }
        var payload = String(parts[1]).replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        while payload.count % 4 != 0 { payload += "=" }
        guard let data = Data(base64Encoded: payload),
            let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else { return nil }
        if let auth = json["https://api.openai.com/auth"] as? [String: Any],
            let id = auth["chatgpt_account_id"] as? String { return id }
        return nil
    }
}

// MARK: - Loopback callback server

/// Receives the OAuth redirect on http://localhost:<port><path> and answers with a small page.
final class OAuthCallbackServer: @unchecked Sendable {
    private let listener: NWListener
    private let expectedPath: String
    private var finished = false

    init(port: UInt16, path: String) throws {
        guard let nwPort = NWEndpoint.Port(rawValue: port) else { throw AIError(message: "Bad callback port.") }
        let parameters = NWParameters.tcp
        parameters.allowLocalEndpointReuse = true
        listener = try NWListener(using: parameters, on: nwPort)
        expectedPath = path
    }

    /// Starts listening; `handler` gets the `code` (or an error message).
    func start(handler: @escaping @Sendable (Result<String, AIError>) -> Void) {
        listener.newConnectionHandler = { [weak self] connection in
            self?.handle(connection, handler: handler)
        }
        listener.start(queue: .global(qos: .userInitiated))
    }

    func stop() {
        listener.cancel()
    }

    private func handle(_ connection: NWConnection, handler: @escaping @Sendable (Result<String, AIError>) -> Void) {
        connection.start(queue: .global(qos: .userInitiated))
        connection.receive(minimumIncompleteLength: 1, maximumLength: 16_384) { [weak self] data, _, _, _ in
            guard let self, let data, let request = String(data: data, encoding: .utf8) else {
                connection.cancel()
                return
            }
            let line = request.split(separator: "\r\n").first.map(String.init) ?? ""
            let target = line.split(separator: " ").dropFirst().first.map(String.init) ?? ""
            let components = URLComponents(string: "http://localhost" + target)
            let items = components?.queryItems ?? []
            let code = items.first { $0.name == "code" }?.value
            let error = items.first { $0.name == "error" }?.value
            let path = components?.path ?? ""

            let ok = path == expectedPath && code != nil
            let body =
                ok
                ? "<html><body style='font-family:-apple-system;padding:40px'><h2>You're signed in.</h2><p>Return to uSentry.</p></body></html>"
                : "<html><body style='font-family:-apple-system;padding:40px'><h2>Sign-in failed.</h2><p>\(error ?? "No code returned.")</p></body></html>"
            let response =
                "HTTP/1.1 200 OK\r\nContent-Type: text/html; charset=utf-8\r\nContent-Length: \(body.utf8.count)\r\nConnection: close\r\n\r\n"
                + body
            connection.send(content: Data(response.utf8), completion: .contentProcessed { _ in connection.cancel() })

            guard !self.finished, path == expectedPath else { return }
            self.finished = true
            if let code {
                handler(.success(code))
            } else {
                handler(.failure(AIError(message: "Sign-in failed: \(error ?? "no code returned").")))
            }
        }
    }
}

// MARK: - Sign-in flow

/// Runs the browser sign-in for a provider and stores the credential in the Keychain.
@MainActor @Observable final class OAuthSignIn {
    enum State: Equatable {
        case idle
        case waiting
        case signedIn(String)
        case failed(String)
    }

    private(set) var states: [AIProvider: State] = [:]
    private var servers: [AIProvider: OAuthCallbackServer] = [:]

    func state(_ provider: AIProvider) -> State { states[provider] ?? .idle }

    func signIn(_ provider: AIProvider) async {
        guard let spec = provider.oauthSpec else {
            states[provider] = .failed("This provider does not support sign-in.")
            return
        }
        states[provider] = .waiting
        let pkce = PKCE()
        let state = PKCE.randomVerifier()
        let path = URLComponents(string: spec.redirectURI)?.path ?? "/"
        do {
            let server = try OAuthCallbackServer(port: spec.port, path: path)
            servers[provider] = server
            let code: String = try await withCheckedThrowingContinuation { continuation in
                server.start { result in
                    switch result {
                    case .success(let value): continuation.resume(returning: value)
                    case .failure(let error): continuation.resume(throwing: error)
                    }
                }
                Task { @MainActor in
                    NSWorkspace.shared.open(spec.authorizeURL(pkce: pkce, state: state))
                }
            }
            server.stop()
            servers[provider] = nil
            var request = spec.tokenRequest(code: code, pkce: pkce, state: state)
            request.timeoutInterval = 60
            let (data, response) = try await URLSession.shared.data(for: request)
            guard (200..<300).contains((response as? HTTPURLResponse)?.statusCode ?? 500) else {
                throw AIError(
                    message: "Token exchange failed (HTTP \((response as? HTTPURLResponse)?.statusCode ?? 0)).")
            }
            let credential = try OAuthTokenResponse.credential(from: data, provider: provider)
            AIKey.writeCredential(credential, provider)
            states[provider] = .signedIn(credential.label ?? "Signed in")
        } catch {
            servers[provider]?.stop()
            servers[provider] = nil
            states[provider] = .failed(error.localizedDescription)
        }
    }

    func cancel(_ provider: AIProvider) {
        servers[provider]?.stop()
        servers[provider] = nil
        if states[provider] == .waiting { states[provider] = .idle }
    }
}

/// Refreshes an OAuth credential with its refresh token and stores the new one.
enum OAuthRefresh {
    static func refresh(_ provider: AIProvider, credential: OAuthCredential) async -> OAuthCredential? {
        guard let spec = provider.oauthSpec, let refreshToken = credential.refreshToken else { return nil }
        var request = spec.refreshRequest(refreshToken)
        request.timeoutInterval = 15
        guard let (data, response) = try? await URLSession.shared.data(for: request),
            ((response as? HTTPURLResponse)?.statusCode ?? 0) == 200,
            let updated = try? OAuthTokenResponse.credential(from: data, provider: provider, previous: credential)
        else { return nil }
        AIKey.writeCredential(updated, provider)
        return updated
    }
}

// MARK: - Import from the provider CLIs already signed in on this Mac

/// Imports tokens from the official CLI sign-ins (Codex CLI, Claude Code, Gemini CLI) when present.
enum OAuthImport {
    static func codexCredential() -> OAuthCredential? {
        let url = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".codex/auth.json")
        return codexCredential(from: url)
    }

    static func codexCredential(from url: URL) -> OAuthCredential? {
        guard let data = try? Data(contentsOf: url),
            let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let tokens = root["tokens"] as? [String: Any],
            let access = tokens["access_token"] as? String, !access.isEmpty
        else { return nil }
        return OAuthCredential(
            accessToken: access, refreshToken: tokens["refresh_token"] as? String, expiresAt: nil,
            accountID: tokens["account_id"] as? String, label: "Codex CLI")
    }

    static func claudeCredential() -> OAuthCredential? {
        let url = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".claude/.credentials.json")
        if let data = try? Data(contentsOf: url) { return claudeCredential(from: data) }
        // macOS: Claude Code keeps its credential in the login Keychain.
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/security")
        process.arguments = ["find-generic-password", "-s", "Claude Code-credentials", "-w"]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
            process.waitUntilExit()
            guard process.terminationStatus == 0 else { return nil }
            return claudeCredential(from: pipe.fileHandleForReading.readDataToEndOfFile())
        } catch {
            return nil
        }
    }

    static func claudeCredential(from data: Data) -> OAuthCredential? {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let oauth = root["claudeAiOauth"] as? [String: Any],
            let access = oauth["accessToken"] as? String, !access.isEmpty
        else { return nil }
        var expires: Date?
        if let ms = oauth["expiresAt"] as? Double { expires = Date(timeIntervalSince1970: ms / 1000) }
        var credential = OAuthCredential(
            accessToken: access, refreshToken: oauth["refreshToken"] as? String, expiresAt: expires,
            accountID: oauth["accountUuid"] as? String, label: "Claude Code")
        if let plan = oauth["subscriptionType"] as? String { credential.label = "Claude Code · \(plan)" }
        return credential
    }

    static func geminiCredential() -> OAuthCredential? {
        let url = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".gemini/oauth_creds.json")
        guard let data = try? Data(contentsOf: url),
            let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let access = root["access_token"] as? String, !access.isEmpty
        else { return nil }
        var expires: Date?
        if let ms = root["expiry_date"] as? Double { expires = Date(timeIntervalSince1970: ms / 1000) }
        return OAuthCredential(
            accessToken: access, refreshToken: root["refresh_token"] as? String, expiresAt: expires, accountID: nil,
            label: "Gemini CLI")
    }

    static func credential(_ provider: AIProvider) -> OAuthCredential? {
        switch provider {
        case .chatgpt: return codexCredential()
        case .claude: return claudeCredential()
        case .gemini: return geminiCredential()
        default: return nil
        }
    }
}
