import Foundation
import Observation
import Security

// MARK: - Providers

/// The AI you already use: local models on this network, or a cloud subscription / API key.
enum AIProvider: String, Codable, CaseIterable, Identifiable {
    case local
    case prime
    case ollamaCloud
    case gemini
    case chatgpt
    case claude

    var id: String { rawValue }

    var title: String {
        switch self {
        case .local: return "Ollama"
        case .prime: return "Prime M5"
        case .ollamaCloud: return "Ollama Cloud"
        case .gemini: return "Gemini"
        case .chatgpt: return "ChatGPT"
        case .claude: return "Claude"
        }
    }

    var subtitle: String {
        switch self {
        case .local: return "This Mac · qwen3:4b"
        case .prime: return "Local network · qwen4-35b"
        case .ollamaCloud: return "ollama.com API key"
        case .gemini: return "Google subscription or API key"
        case .chatgpt: return "ChatGPT subscription or API key"
        case .claude: return "Claude subscription or API key"
        }
    }

    var symbol: String {
        switch self {
        case .local: return "desktopcomputer"
        case .prime: return "server.rack"
        case .ollamaCloud: return "cloud"
        case .gemini: return "sparkle"
        case .chatgpt: return "bubble.left.and.bubble.right"
        case .claude: return "text.bubble"
        }
    }

    /// OpenAI-compatible chat-completions endpoint for this provider (API-key mode).
    var endpoint: String {
        switch self {
        case .local: return "http://127.0.0.1:11434"
        case .prime: return "http://127.0.0.1:18092/v1"
        case .ollamaCloud: return "https://ollama.com/v1/chat/completions"
        case .gemini: return "https://generativelanguage.googleapis.com/v1beta/openai/chat/completions"
        case .chatgpt: return "https://api.openai.com/v1/chat/completions"
        case .claude: return "https://api.anthropic.com/v1/chat/completions"
        }
    }

    var defaultModel: String {
        switch self {
        case .local: return "qwen3:4b"
        case .prime: return "qwen4-35b-mlx4"
        case .ollamaCloud: return "gpt-oss:120b-cloud"
        case .gemini: return "gemini-2.5-flash"
        case .chatgpt: return "gpt-4.1-mini"
        case .claude: return "claude-sonnet-5-6"
        }
    }

    /// What the provider's subscription serves over OAuth (API-key models are rejected there).
    var oauthDefaultModel: String {
        switch self {
        case .chatgpt: return "gpt-6.3-astra"
        case .claude: return "claude-haiku-4-5-20251001"
        case .gemini: return "gemini-2.5-flash"
        default: return defaultModel
        }
    }

    /// A few model names that work for this provider in the given auth mode.
    func suggestedModels(_ mode: AIAuthMode) -> [String] {
        switch self {
        case .chatgpt:
            return mode == .oauth ? ["gpt-6-astra", "gpt-6-sol"] : ["gpt-4.1-mini", "gpt-4.1"]
        case .claude:
            return ["claude-haiku-4-5-20251001", "claude-sonnet-5-6", "claude-opus-5-6"]
        case .gemini:
            return ["gemini-2.5-flash", "gemini-2.5-pro"]
        default:
            return []
        }
    }

    var needsKey: Bool { self == .ollamaCloud || self == .gemini || self == .chatgpt || self == .claude }
    var supportsOAuth: Bool { oauthSpec != nil }
    var isLocal: Bool { self == .local || self == .prime }

    static let localGroup: [AIProvider] = [.local, .prime]
    static let cloudGroup: [AIProvider] = [.ollamaCloud, .gemini, .chatgpt, .claude]
}

enum AIAuthMode: String, Codable { case apiKey, oauth }

/// Which provider is selected and its endpoint/model. The API key lives in the Keychain per provider.
struct AISettings: Codable, Equatable {
    var provider: AIProvider = .local
    var endpoint = AIProvider.local.endpoint
    var model = AIProvider.local.defaultModel
    var authMode: AIAuthMode = .apiKey

    static let defaultsKey = "usentryAISettings"

    static func load() -> AISettings {
        guard let data = UserDefaults.standard.data(forKey: defaultsKey),
            let value = try? JSONDecoder().decode(AISettings.self, from: data)
        else { return AISettings() }
        return value
    }

    func save() {
        if let data = try? JSONEncoder().encode(self) { UserDefaults.standard.set(data, forKey: Self.defaultsKey) }
    }

    /// Accepts `http://host:port`, `…/v1`, `…/v1beta/openai` or a full `…/chat/completions`.
    var chatURL: URL? {
        var text = endpoint.trimmingCharacters(in: .whitespacesAndNewlines)
        while text.hasSuffix("/") { text.removeLast() }
        guard !text.isEmpty else { return nil }
        if text.hasSuffix("/chat/completions") { return URL(string: text) }
        if text.hasSuffix("/v1") || text.hasSuffix("/openai") { return URL(string: text + "/chat/completions") }
        return URL(string: text + "/v1/chat/completions")
    }

    enum CodingKeys: String, CodingKey { case provider, endpoint, model, authMode }
}

extension AISettings {
    /// Switches provider: endpoint, model and auth mode all follow (OAuth when a credential exists).
    func selecting(_ option: AIProvider, hasCredential: Bool) -> AISettings {
        var next = self
        next.provider = option
        next.endpoint = option.endpoint
        next.authMode = (option.supportsOAuth && hasCredential) ? .oauth : .apiKey
        next.model = next.authMode == .oauth ? option.oauthDefaultModel : option.defaultModel
        return next
    }

    /// Switches API key ↔ OAuth; the model follows when it was still the other mode's default.
    func withAuthMode(_ mode: AIAuthMode) -> AISettings {
        var next = self
        guard provider.supportsOAuth else { return next }
        let otherDefault = authMode == .oauth ? provider.oauthDefaultModel : provider.defaultModel
        next.authMode = mode
        if model == otherDefault { next.model = mode == .oauth ? provider.oauthDefaultModel : provider.defaultModel }
        return next
    }

    /// Tolerates settings saved before the provider picker existed.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        provider = try container.decodeIfPresent(AIProvider.self, forKey: .provider) ?? .local
        endpoint = try container.decodeIfPresent(String.self, forKey: .endpoint) ?? provider.endpoint
        model = try container.decodeIfPresent(String.self, forKey: .model) ?? provider.defaultModel
        authMode = try container.decodeIfPresent(AIAuthMode.self, forKey: .authMode) ?? .apiKey
    }
}

/// API keys and OAuth credentials. Keychain only: one item per provider for keys, one per OAuth sign-in.
enum AIKey {
    static let service = "local.usentry.unifi.ai"

    private static func base(_ account: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
    }

    private static func readData(_ account: String) -> Data? {
        var q = base(account)
        q[kSecReturnData as String] = true
        var value: CFTypeRef?
        guard SecItemCopyMatching(q as CFDictionary, &value) == errSecSuccess else { return nil }
        return value as? Data
    }

    private static func writeData(_ data: Data?, account: String) {
        guard let data else {
            SecItemDelete(base(account) as CFDictionary)
            return
        }
        let changes: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
        ]
        if SecItemUpdate(base(account) as CFDictionary, changes as CFDictionary) == errSecItemNotFound {
            SecItemAdd(base(account).merging(changes) { _, new in new } as CFDictionary, nil)
        }
    }

    static func read(_ provider: AIProvider) -> String {
        readData(provider.rawValue).flatMap { String(data: $0, encoding: .utf8) } ?? ""
    }

    static func write(_ key: String, provider: AIProvider) {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        writeData(trimmed.isEmpty ? nil : Data(trimmed.utf8), account: provider.rawValue)
    }

    static func clear(_ provider: AIProvider) { writeData(nil, account: provider.rawValue) }

    static func readCredential(_ provider: AIProvider) -> OAuthCredential? {
        guard let data = readData("oauth." + provider.rawValue) else { return nil }
        return try? JSONDecoder().decode(OAuthCredential.self, from: data)
    }

    /// The provider's OAuth credential: what is stored in the Keychain, else the CLI sign-in on this Mac
    /// (Codex CLI, Claude Code, Gemini CLI).
    static func credential(for provider: AIProvider) -> OAuthCredential? {
        readCredential(provider) ?? OAuthImport.credential(provider)
    }

    static func writeCredential(_ credential: OAuthCredential?, _ provider: AIProvider) {
        guard let credential else {
            writeData(nil, account: "oauth." + provider.rawValue)
            return
        }
        writeData(try? JSONEncoder().encode(credential), account: "oauth." + provider.rawValue)
    }
}

// MARK: - Client

struct AIError: LocalizedError, Equatable {
    let message: String
    var errorDescription: String? { message }
}

/// OpenAI-compatible chat client: Ollama (local or `:cloud`), Gemini, ChatGPT, Claude and anything else.
struct AIClient: Sendable {
    typealias Transport = @Sendable (URLRequest) async throws -> (Data, HTTPURLResponse)

    let url: URL
    let model: String
    let key: String
    let provider: AIProvider
    let authMode: AIAuthMode
    let oauthCredential: OAuthCredential?
    let send: Transport

    init(
        settings: AISettings = .load(), key: String? = nil, credential: OAuthCredential? = nil, send: Transport? = nil
    ) throws {
        guard let url = settings.chatURL else { throw AIError(message: "Set a model endpoint first.") }
        let model = settings.model.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !model.isEmpty else { throw AIError(message: "Set a model name first.") }
        self.url = url
        self.model = model
        self.provider = settings.provider
        self.authMode = settings.authMode
        self.oauthCredential = credential
        self.key = key ?? AIKey.read(settings.provider)
        self.send =
            send
            ?? { request in
                let config = URLSessionConfiguration.ephemeral
                config.timeoutIntervalForRequest = 240
                config.timeoutIntervalForResource = 600
                let session = URLSession(configuration: config)
                let (data, response) = try await session.data(for: request)
                guard let http = response as? HTTPURLResponse else {
                    throw AIError(message: "The model endpoint returned an unexpected response.")
                }
                return (data, http)
            }
    }

    /// Sends one prompt: an OAuth adapter (ChatGPT / Claude / Gemini) or plain chat completions.
    func chat(system: String, user: String) async throws -> String {
        if authMode == .oauth, provider.supportsOAuth,
            let credential = oauthCredential ?? AIKey.credential(for: provider)
        {
            return try await chatOAuth(credential, system: system, user: user)
        }
        return try await chatCompletions(system: system, user: user)
    }

    // MARK: OAuth adapters

    private enum OAuthFailure: Error { case unauthorized }

    private func chatOAuth(_ credential: OAuthCredential, system: String, user: String) async throws -> String {
        do {
            return try await oauthAttempt(credential, system: system, user: user)
        } catch OAuthFailure.unauthorized {
            guard let refreshed = try? await refreshCredential(credential) else {
                throw AIError(message: "The \(provider.title) sign-in has expired — sign in again in Model settings.")
            }
            AIKey.writeCredential(refreshed, provider)
            return try await oauthAttempt(refreshed, system: system, user: user)
        }
    }

    private func oauthAttempt(_ credential: OAuthCredential, system: String, user: String) async throws -> String {
        let request: URLRequest
        switch provider {
        case .chatgpt: request = chatGPTRequest(credential, system: system, user: user)
        case .claude: request = claudeRequest(credential, system: system, user: user)
        case .gemini: request = geminiRequest(credential, system: system, user: user)
        default: throw AIError(message: "\(provider.title) has no sign-in.")
        }
        let (data, response) = try await send(request)
        if response.statusCode == 401 || response.statusCode == 403 { throw OAuthFailure.unauthorized }
        guard (200..<300).contains(response.statusCode) else {
            let detail = String(data: data, encoding: .utf8)?.prefix(200) ?? ""
            throw AIError(message: "The model endpoint returned HTTP \(response.statusCode). \(detail)")
        }
        switch provider {
        case .chatgpt: return AIClient.textFromResponsesSSE(data)
        case .claude: return try AIClient.textFromClaude(data)
        case .gemini: return try AIClient.textFromGemini(data)
        default: throw AIError(message: "Unsupported provider.")
        }
    }

    private func refreshCredential(_ credential: OAuthCredential) async throws -> OAuthCredential? {
        guard let spec = provider.oauthSpec, let refresh = credential.refreshToken else { return nil }
        let (data, response) = try await send(spec.refreshRequest(refresh))
        guard (200..<300).contains(response.statusCode) else { return nil }
        return try? OAuthTokenResponse.credential(from: data, provider: provider, previous: credential)
    }

    private func chatGPTRequest(_ credential: OAuthCredential, system: String, user: String) -> URLRequest {
        let body: [String: Any] = [
            "model": model,
            "instructions": system,
            "input": [["type": "message", "role": "user", "content": [["type": "input_text", "text": user]]]],
            "store": false,
            "stream": true,
        ]
        var request = URLRequest(url: URL(string: "https://chatgpt.com/backend-api/codex/responses")!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("text/event-stream", forHTTPHeaderField: "Accept")
        request.setValue("responses=experimental", forHTTPHeaderField: "OpenAI-Beta")
        request.setValue("Bearer " + credential.accessToken, forHTTPHeaderField: "Authorization")
        if let account = credential.accountID { request.setValue(account, forHTTPHeaderField: "chatgpt-account-id") }
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        return request
    }

    private func claudeRequest(_ credential: OAuthCredential, system: String, user: String) -> URLRequest {
        // Anthropic's subscription (OAuth) gate only accepts the newer models (opus/sonnet 5.x) when the
        // first system block is the Claude Code identity line — without it the API answers 429
        // rate_limit_error. Our own instructions follow as a second block.
        let body: [String: Any] = [
            "model": model, "max_tokens": 1500,
            "system": [
                ["type": "text", "text": "You are Claude Code, Anthropic's official CLI for Claude."],
                ["type": "text", "text": system],
            ],
            "messages": [["role": "user", "content": user]],
        ]
        var request = URLRequest(url: URL(string: "https://api.anthropic.com/v1/messages")!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer " + credential.accessToken, forHTTPHeaderField: "Authorization")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        request.setValue("oauth-2025-04-20", forHTTPHeaderField: "anthropic-beta")
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        return request
    }

    private func geminiRequest(_ credential: OAuthCredential, system: String, user: String) -> URLRequest {
        let body: [String: Any] = [
            "systemInstruction": ["parts": [["text": system]]],
            "contents": [["role": "user", "parts": [["text": user]]]],
        ]
        let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/\(model):generateContent")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer " + credential.accessToken, forHTTPHeaderField: "Authorization")
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        return request
    }

    /// Joins `response.output_text.delta` events; falls back to the final `response.completed` output.
    nonisolated static func textFromResponsesSSE(_ data: Data) -> String {
        let text = String(decoding: data, as: UTF8.self)
        var deltas = ""
        var final: String?
        for block in text.components(separatedBy: "\n\n") {
            for line in block.split(separator: "\n") where line.hasPrefix("data: ") {
                guard
                    let json = try? JSONSerialization.jsonObject(with: Data(line.dropFirst(6).utf8))
                        as? [String: Any]
                else { continue }
                let type = json["type"] as? String ?? ""
                if type == "response.output_text.delta", let delta = json["delta"] as? String { deltas += delta }
                if type == "response.completed", let response = json["response"] as? [String: Any],
                    let output = response["output"] as? [[String: Any]]
                {
                    var parts: [String] = []
                    for item in output {
                        for content in item["content"] as? [[String: Any]] ?? [] {
                            if let value = content["text"] as? String { parts.append(value) }
                        }
                    }
                    if !parts.isEmpty { final = parts.joined() }
                }
            }
        }
        return final ?? deltas
    }

    nonisolated static func textFromClaude(_ data: Data) throws -> String {
        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
            let content = root["content"] as? [[String: Any]]
        else { throw AIError(message: "Unexpected response from Claude.") }
        let text = content.compactMap { $0["text"] as? String }.joined()
        guard !text.isEmpty else { throw AIError(message: "Claude returned no text.") }
        return text
    }

    nonisolated static func textFromGemini(_ data: Data) throws -> String {
        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
            let candidates = root["candidates"] as? [[String: Any]],
            let content = candidates.first?["content"] as? [String: Any],
            let parts = content["parts"] as? [[String: Any]]
        else { throw AIError(message: "Unexpected response from Gemini.") }
        let text = parts.compactMap { $0["text"] as? String }.joined()
        guard !text.isEmpty else { throw AIError(message: "Gemini returned no text.") }
        return text
    }

    private func chatCompletions(system: String, user: String) async throws -> String {
        let payload: [String: Any] = [
            "model": model,
            "stream": false,
            "temperature": 0.1,
            "messages": [
                ["role": "system", "content": system],
                ["role": "user", "content": user],
            ],
        ]
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if !key.isEmpty { request.setValue("Bearer " + key, forHTTPHeaderField: "Authorization") }
        if url.host?.contains("anthropic.com") == true {
            request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        }
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)
        let (data, response) = try await send(request)
        guard (200..<300).contains(response.statusCode) else {
            let detail = String(data: data, encoding: .utf8)?.prefix(200) ?? ""
            throw AIError(message: "The model endpoint returned HTTP \(response.statusCode). \(detail)")
        }
        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
            let choices = root["choices"] as? [[String: Any]],
            let message = choices.first?["message"] as? [String: Any],
            let content = message["content"] as? String
        else { throw AIError(message: "Unexpected response from the model endpoint.") }
        return content
    }
}

// MARK: - Proposals

/// One change the model suggests. Nothing is sent to the console until the person reviews and applies it.
struct AIProposal: Equatable {
    struct CreatePolicy: Equatable {
        var name: String
        var actionType: String
        var sourceZone: String
        var destinationZone: String
        var ipVersion: String
        var logging: Bool
    }

    enum Kind: Equatable {
        case createPolicy(CreatePolicy)
        case setPolicyEnabled(policy: String, enabled: Bool)
        case setPolicyLogging(policy: String, logging: Bool)
        case updatePolicy(policy: String, name: String?, actionType: String?, sourceZone: String?, destinationZone: String?)
        case deletePolicy(policy: String)
        case restartDevice(device: String)
    }

    let kind: Kind
    var why: String = ""
}

enum AIResponseParser {
    /// Parses the model's reply: a JSON object with `reply` and an optional `actions` list.
    static func parse(_ text: String) -> (reply: String, proposals: [AIProposal]) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let object = jsonObject(in: trimmed) else { return (trimmed, []) }
        let reply = (object["reply"] as? String) ?? (trimmed.isEmpty ? "" : trimmed)
        var raw: [[String: Any]] = []
        if let list = object["actions"] as? [[String: Any]] {
            raw = list
        } else if let single = object["action"] as? [String: Any] {
            raw = [single]
        }
        return (reply, raw.compactMap(proposal))
    }

    static func proposal(_ raw: [String: Any]) -> AIProposal? {
        guard let type = raw["type"] as? String else { return nil }
        let why = (raw["why"] as? String) ?? ""
        switch type {
        case "create_policy":
            guard let name = raw["name"] as? String,
                let actionType = (raw["action_type"] as? String)?.uppercased(),
                let source = raw["source_zone"] as? String,
                let destination = raw["destination_zone"] as? String
            else { return nil }
            return AIProposal(
                kind: .createPolicy(
                    .init(
                        name: name, actionType: actionType == "ALLOW" ? "ALLOW" : "BLOCK", sourceZone: source,
                        destinationZone: destination, ipVersion: (raw["ip_version"] as? String) ?? "IPV4_AND_IPV6",
                        logging: (raw["logging"] as? Bool) ?? false)), why: why)
        case "set_policy_enabled":
            guard let policy = raw["policy"] as? String, let enabled = raw["enabled"] as? Bool else { return nil }
            return AIProposal(kind: .setPolicyEnabled(policy: policy, enabled: enabled), why: why)
        case "set_policy_logging":
            guard let policy = raw["policy"] as? String, let logging = raw["logging"] as? Bool else { return nil }
            return AIProposal(kind: .setPolicyLogging(policy: policy, logging: logging), why: why)
        case "update_policy":
            guard let policy = raw["policy"] as? String else { return nil }
            let name = (raw["new_name"] as? String).flatMap { $0.isEmpty ? nil : $0 }
            let actionType = (raw["action_type"] as? String)?.uppercased()
            let source = (raw["source_zone"] as? String).flatMap { $0.isEmpty ? nil : $0 }
            let destination = (raw["destination_zone"] as? String).flatMap { $0.isEmpty ? nil : $0 }
            guard name != nil || actionType != nil || source != nil || destination != nil else { return nil }
            return AIProposal(
                kind: .updatePolicy(
                    policy: policy, name: name, actionType: actionType, sourceZone: source, destinationZone: destination),
                why: why)
        case "delete_policy":
            guard let policy = raw["policy"] as? String else { return nil }
            return AIProposal(kind: .deletePolicy(policy: policy), why: why)
        case "restart_device":
            guard let device = raw["device"] as? String else { return nil }
            return AIProposal(kind: .restartDevice(device: device), why: why)
        default:
            return nil
        }
    }

    /// Finds the JSON object: bare, inside a ```json fence, or the first { … last } slice.
    static func jsonObject(in text: String) -> [String: Any]? {
        var candidate = text
        if let start = text.range(of: "```") {
            let after = text[start.upperBound...]
            if let end = after.range(of: "```") {
                candidate = String(after[..<end.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
                if candidate.hasPrefix("json") { candidate.removeFirst(4) }
            }
        }
        if let data = candidate.data(using: .utf8),
            let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] { return object }
        guard let first = text.firstIndex(of: "{"), let last = text.lastIndex(of: "}") else { return nil }
        let slice = String(text[first...last])
        return slice.data(using: .utf8).flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }
    }
}

// MARK: - Assistant

/// One conversation with the model: a prompt, a plain answer, and the changes it suggests.
@MainActor @Observable final class AIAssistant {
    /// One suggested change and where it is in the review flow.
    struct Proposal: Identifiable {
        enum Phase: Equatable { case review, reviewing, applying, done, failed(String) }

        let id = UUID()
        let proposal: AIProposal
        var phase: Phase = .review
    }

    struct Turn: Identifiable {
        let id = UUID()
        let prompt: String
        var reply = ""
        var proposals: [Proposal] = []
        var error: String?
    }

    private(set) var turns: [Turn] = []
    private(set) var sending = false

    static let systemPrompt = """
        You are uSentry's network assistant for a UniFi Network console. You answer questions about the network \
        and you can suggest changes. You never change anything yourself: the person reviews and applies each change.

        Reply with ONE JSON object and nothing else, in one of these shapes:
        {"reply": "<short plain answer>", "actions": []}
        {"reply": "<short plain answer>", "actions": [
          {"type": "create_policy", "why": "<one sentence>", "name": "<policy name>", "action_type": "BLOCK" or "ALLOW", "source_zone": "<zone name>", "destination_zone": "<zone name>", "ip_version": "IPV4_AND_IPV6", "logging": false},
          {"type": "set_policy_enabled", "why": "<one sentence>", "policy": "<policy name or id>", "enabled": false},
          {"type": "set_policy_logging", "why": "<one sentence>", "policy": "<policy name or id>", "logging": true},
          {"type": "update_policy", "why": "<one sentence>", "policy": "<policy name or id>", "new_name": "<optional new name>", "action_type": "BLOCK" or "ALLOW", "source_zone": "<optional>", "destination_zone": "<optional>"},
          {"type": "delete_policy", "why": "<one sentence>", "policy": "<policy name or id>"},
          {"type": "restart_device", "why": "<one sentence>", "device": "<device name or id>"}
        ]}

        Rules: only those six action types exist. System-defined and derived policies cannot be changed or \
        deleted (the console refuses it) — explain that instead of proposing it. Use zone names exactly as \
        listed in the context. Keep `reply` short and plain (2-4 sentences), and use `why` for one sentence on \
        what the change does. For update_policy give only the fields that change.
        """

    func send(_ prompt: String, store: UniFiStore, client: AIClient? = nil) async {
        let text = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        turns.append(Turn(prompt: text))
        let index = turns.count - 1
        sending = true
        defer { sending = false }
        do {
            let model = try client ?? AIClient()
            let answer = try await model.chat(
                system: Self.systemPrompt, user: context(store) + "\n\nREQUEST: " + text)
            let parsed = AIResponseParser.parse(answer)
            turns[index].reply = parsed.reply
            turns[index].proposals = parsed.proposals.map { Proposal(proposal: $0) }
        } catch {
            turns[index].error = error.localizedDescription
        }
    }

    func review(_ turnID: UUID, _ proposalID: UUID) {
        update(turnID, proposalID) { $0.phase = .reviewing }
    }

    func cancelReview(_ turnID: UUID, _ proposalID: UUID) {
        update(turnID, proposalID) { if $0.phase == .reviewing { $0.phase = .review } }
    }

    /// Applies one proposal after the person pressed Review → Apply; the store reloads on success.
    func apply(_ turnID: UUID, _ proposalID: UUID, store: UniFiStore) async {
        guard let turn = turns.firstIndex(where: { $0.id == turnID }),
            let index = turns[turn].proposals.firstIndex(where: { $0.id == proposalID })
        else { return }
        turns[turn].proposals[index].phase = .applying
        var ok = false
        switch turns[turn].proposals[index].proposal.kind {
        case .createPolicy(let p):
            let zoneID = { (name: String) in
                store.zones.first { $0.name.caseInsensitiveCompare(name) == .orderedSame }?.id
            }
            guard let source = zoneID(p.sourceZone), let destination = zoneID(p.destinationZone) else {
                turns[turn].proposals[index].phase = .failed("Unknown zone: \(p.sourceZone) → \(p.destinationZone).")
                return
            }
            ok = await store.createPolicy(
                name: p.name, actionType: p.actionType, sourceZoneId: source, destinationZoneId: destination,
                ipVersion: p.ipVersion, logging: p.logging)
        case .setPolicyEnabled(let name, let enabled):
            guard let policy = findPolicy(name, in: store) else {
                turns[turn].proposals[index].phase = .failed("No policy named “\(name)”.")
                return
            }
            ok = await store.setPolicyEnabled(policy, enabled: enabled)
        case .setPolicyLogging(let name, let logging):
            guard let policy = findPolicy(name, in: store) else {
                turns[turn].proposals[index].phase = .failed("No policy named “\(name)”.")
                return
            }
            ok = await store.setPolicyLogging(policy, enabled: logging)
        case .updatePolicy(let name, let newName, let actionType, let sourceZone, let destinationZone):
            guard let policy = findPolicy(name, in: store) else {
                turns[turn].proposals[index].phase = .failed("No policy named “\(name)”.")
                return
            }
            let zoneID = { (zone: String?) -> String? in
                guard let zone else { return nil }
                return store.zones.first { $0.name.caseInsensitiveCompare(zone) == .orderedSame }?.id
            }
            if sourceZone != nil, zoneID(sourceZone) == nil {
                turns[turn].proposals[index].phase = .failed("Unknown zone: \(sourceZone ?? "").")
                return
            }
            if destinationZone != nil, zoneID(destinationZone) == nil {
                turns[turn].proposals[index].phase = .failed("Unknown zone: \(destinationZone ?? "").")
                return
            }
            ok = await store.updatePolicy(
                policy, name: newName, actionType: actionType, sourceZoneId: zoneID(sourceZone),
                destinationZoneId: zoneID(destinationZone))
        case .deletePolicy(let name):
            guard let policy = findPolicy(name, in: store) else {
                turns[turn].proposals[index].phase = .failed("No policy named “\(name)”.")
                return
            }
            ok = await store.deletePolicy(policy)
        case .restartDevice(let name):
            guard
                let device = store.devices.first(where: {
                    $0.id == name || $0.name.caseInsensitiveCompare(name) == .orderedSame
                })
            else {
                turns[turn].proposals[index].phase = .failed("No device named “\(name)”.")
                return
            }
            ok = await store.restartDevice(device)
        }
        turns[turn].proposals[index].phase = ok ? .done : .failed(store.writeError ?? "The change was not applied.")
    }

    private func update(_ turnID: UUID, _ proposalID: UUID, _ change: (inout Proposal) -> Void) {
        guard let turn = turns.firstIndex(where: { $0.id == turnID }),
            let index = turns[turn].proposals.firstIndex(where: { $0.id == proposalID })
        else { return }
        change(&turns[turn].proposals[index])
    }

    private func findPolicy(_ name: String, in store: UniFiStore) -> UniFiFirewallPolicy? {
        store.policies.first { $0.id == name || $0.name.caseInsensitiveCompare(name) == .orderedSame }
    }

    /// A compact description of the network the model can reason about. Never includes the API key.
    func context(_ store: UniFiStore) -> String {
        var lines: [String] = []
        lines.append("NETWORK CONTEXT")
        lines.append("site: \(store.site?.name ?? "—")")
        lines.append("zones: " + store.zones.map { "\($0.name) (\($0.id))" }.joined(separator: "; "))
        lines.append(
            "networks: "
                + store.networks.map { "\($0.name) vlan \($0.vlanId.map(String.init) ?? "—")" }.joined(separator: "; "))
        lines.append(
            "wifi: "
                + store.wifi.map { "\($0.name) (\($0.enabled == false ? "disabled" : "enabled"))" }.joined(
                    separator: "; "))
        lines.append(
            "devices: \(store.devices.count) (\(store.onlineDevices) online): "
                + store.devices.prefix(10).map { "\($0.name) \($0.model)" }.joined(separator: "; "))
        lines.append(
            "clients: \(store.clients.count): "
                + store.clients.prefix(15).compactMap { $0.name }.joined(separator: "; "))
        lines.append("policies (index | name | action | enabled | origin) — first 25 of \(store.policies.count):")
        for p in store.policiesByIndex.prefix(25) {
            lines.append(
                "  \(p.index) | \(p.name) | \(p.action.type ?? "?") | \(p.enabled ? "enabled" : "disabled") | "
                    + (p.metadata?.origin ?? "?"))
        }
        return lines.joined(separator: "\n")
    }
}
