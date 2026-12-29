import Foundation
import Observation
import Security

// MARK: - Providers

/// The AI you already use: a local model on this Mac or a cloud subscription.
enum AIProvider: String, Codable, CaseIterable, Identifiable {
    case local
    case gemini
    case chatgpt
    case claude

    var id: String { rawValue }

    var title: String {
        switch self {
        case .local: return "Local model"
        case .gemini: return "Gemini"
        case .chatgpt: return "ChatGPT"
        case .claude: return "Claude"
        }
    }

    var subtitle: String {
        switch self {
        case .local: return "On your own computer"
        case .gemini: return "Your Google subscription"
        case .chatgpt: return "Your ChatGPT subscription"
        case .claude: return "Your Claude subscription"
        }
    }

    var symbol: String {
        switch self {
        case .local: return "desktopcomputer"
        case .gemini: return "sparkle"
        case .chatgpt: return "bubble.left.and.bubble.right"
        case .claude: return "text.bubble"
        }
    }

    /// OpenAI-compatible chat-completions endpoint for this provider.
    var endpoint: String {
        switch self {
        case .local: return "http://127.0.0.1:11434"
        case .gemini: return "https://generativelanguage.googleapis.com/v1beta/openai/chat/completions"
        case .chatgpt: return "https://api.openai.com/v1/chat/completions"
        case .claude: return "https://api.anthropic.com/v1/chat/completions"
        }
    }

    var defaultModel: String {
        switch self {
        case .local: return "qwen3:4b"
        case .gemini: return "gemini-2.5-flash"
        case .chatgpt: return "gpt-4.1-mini"
        case .claude: return "claude-sonnet-4-5"
        }
    }

    var needsKey: Bool { self != .local }
}

// MARK: - Settings

/// Which provider is selected and its endpoint/model. The API key lives in the Keychain per provider.
struct AISettings: Codable, Equatable {
    var provider: AIProvider = .local
    var endpoint = AIProvider.local.endpoint
    var model = AIProvider.local.defaultModel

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

    enum CodingKeys: String, CodingKey { case provider, endpoint, model }
}

extension AISettings {
    /// Tolerates settings saved before the provider picker existed.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        provider = try container.decodeIfPresent(AIProvider.self, forKey: .provider) ?? .local
        endpoint = try container.decodeIfPresent(String.self, forKey: .endpoint) ?? provider.endpoint
        model = try container.decodeIfPresent(String.self, forKey: .model) ?? provider.defaultModel
    }
}

/// The API key for a cloud provider (local models need none). Keychain only, one item per provider.
enum AIKey {
    static let service = "local.usentry.unifi.ai"

    private static func query(_ provider: AIProvider) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service,
            kSecAttrAccount as String: provider.rawValue,
        ]
    }

    static func read(_ provider: AIProvider) -> String {
        var q = query(provider)
        q[kSecReturnData as String] = true
        var value: CFTypeRef?
        guard SecItemCopyMatching(q as CFDictionary, &value) == errSecSuccess, let data = value as? Data else {
            return ""
        }
        return String(data: data, encoding: .utf8) ?? ""
    }

    static func write(_ key: String, provider: AIProvider) {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            clear(provider)
            return
        }
        let changes: [String: Any] = [
            kSecValueData as String: Data(trimmed.utf8),
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
        ]
        if SecItemUpdate(query(provider) as CFDictionary, changes as CFDictionary) == errSecItemNotFound {
            SecItemAdd(query(provider).merging(changes) { _, new in new } as CFDictionary, nil)
        }
    }

    static func clear(_ provider: AIProvider) { SecItemDelete(query(provider) as CFDictionary) }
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
    let send: Transport

    init(settings: AISettings = .load(), key: String? = nil, send: Transport? = nil) throws {
        guard let url = settings.chatURL else { throw AIError(message: "Set a model endpoint first.") }
        let model = settings.model.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !model.isEmpty else { throw AIError(message: "Set a model name first.") }
        self.url = url
        self.model = model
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

    func chat(system: String, user: String) async throws -> String {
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
          {"type": "set_policy_logging", "why": "<one sentence>", "policy": "<policy name or id>", "logging": true}
        ]}

        Rules: only those three action types exist. System-defined and derived policies cannot be changed \
        (the console refuses it). Use zone names exactly as listed in the context. Keep `reply` short and plain \
        (2-4 sentences), and use `why` for one sentence on what the change does.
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
    private func context(_ store: UniFiStore) -> String {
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
