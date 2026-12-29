import Foundation
import Observation
import Security

// MARK: - Settings

/// The model endpoint: any OpenAI-compatible server — Ollama on this Mac, another machine, or a cloud API.
struct AISettings: Codable, Equatable {
    var endpoint = "http://127.0.0.1:11434"
    var model = "qwen3:4b"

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

    /// Accepts `http://host:port`, `…/v1` or the full `…/v1/chat/completions`.
    var chatURL: URL? {
        var text = endpoint.trimmingCharacters(in: .whitespacesAndNewlines)
        while text.hasSuffix("/") { text.removeLast() }
        guard !text.isEmpty else { return nil }
        if text.hasSuffix("/chat/completions") { return URL(string: text) }
        if text.hasSuffix("/v1") { return URL(string: text + "/chat/completions") }
        return URL(string: text + "/v1/chat/completions")
    }
}

/// The API key for a cloud endpoint (local models need none). Keychain only, never UserDefaults.
enum AIKey {
    static let service = "local.usentry.unifi.ai"

    private static var query: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service,
            kSecAttrAccount as String: "apiKey",
        ]
    }

    static func read() -> String {
        var q = query
        q[kSecReturnData as String] = true
        var value: CFTypeRef?
        guard SecItemCopyMatching(q as CFDictionary, &value) == errSecSuccess, let data = value as? Data else {
            return ""
        }
        return String(data: data, encoding: .utf8) ?? ""
    }

    static func write(_ key: String) {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            clear()
            return
        }
        let changes: [String: Any] = [
            kSecValueData as String: Data(trimmed.utf8),
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
        ]
        if SecItemUpdate(query as CFDictionary, changes as CFDictionary) == errSecItemNotFound {
            SecItemAdd(query.merging(changes) { _, new in new } as CFDictionary, nil)
        }
    }

    static func clear() { SecItemDelete(query as CFDictionary) }
}

// MARK: - Client

struct AIError: LocalizedError, Equatable {
    let message: String
    var errorDescription: String? { message }
}

/// OpenAI-compatible chat client. Works with Ollama (local or `:cloud` models), LM Studio and hosted APIs.
struct AIClient: Sendable {
    typealias Transport = @Sendable (URLRequest) async throws -> (Data, HTTPURLResponse)

    let url: URL
    let model: String
    let key: String
    let send: Transport

    init(settings: AISettings = .load(), key: String = AIKey.read(), send: Transport? = nil) throws {
        guard let url = settings.chatURL else { throw AIError(message: "Set a model endpoint first.") }
        let model = settings.model.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !model.isEmpty else { throw AIError(message: "Set a model name first.") }
        self.url = url
        self.model = model
        self.key = key
        self.send =
            send
            ?? { request in
                let config = URLSessionConfiguration.ephemeral
                config.timeoutIntervalForRequest = 120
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

enum AIAction: Equatable {
    struct CreatePolicy: Equatable {
        var name: String
        var actionType: String
        var sourceZone: String
        var destinationZone: String
        var ipVersion: String
        var logging: Bool
    }
    case createPolicy(CreatePolicy)
    case setPolicyEnabled(policy: String, enabled: Bool)
    case setPolicyLogging(policy: String, logging: Bool)
}

enum AIResponseParser {
    /// Parses the model's reply: a JSON object with `reply` and an optional `action`.
    static func parse(_ text: String) -> (reply: String, action: AIAction?) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let object = jsonObject(in: trimmed) else { return (trimmed, nil) }
        let reply = (object["reply"] as? String) ?? (trimmed.isEmpty ? "" : trimmed)
        guard let action = object["action"] as? [String: Any], let type = action["type"] as? String else {
            return (reply, nil)
        }
        switch type {
        case "create_policy":
            guard let name = action["name"] as? String,
                let actionType = (action["action_type"] as? String)?.uppercased(),
                let source = action["source_zone"] as? String,
                let destination = action["destination_zone"] as? String
            else { return (reply, nil) }
            return (
                reply,
                .createPolicy(
                    AIAction.CreatePolicy(
                        name: name, actionType: actionType == "ALLOW" ? "ALLOW" : "BLOCK", sourceZone: source,
                        destinationZone: destination, ipVersion: (action["ip_version"] as? String) ?? "IPV4_AND_IPV6",
                        logging: (action["logging"] as? Bool) ?? false))
            )
        case "set_policy_enabled":
            guard let policy = action["policy"] as? String, let enabled = action["enabled"] as? Bool else {
                return (reply, nil)
            }
            return (reply, .setPolicyEnabled(policy: policy, enabled: enabled))
        case "set_policy_logging":
            guard let policy = action["policy"] as? String, let logging = action["logging"] as? Bool else {
                return (reply, nil)
            }
            return (reply, .setPolicyLogging(policy: policy, logging: logging))
        default:
            return (reply, nil)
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

/// One conversation with the model. Nothing reaches the console until the person presses Apply.
@MainActor @Observable final class AIAssistant {
    struct Turn: Identifiable {
        let id = UUID()
        let prompt: String
        var reply = ""
        var action: AIAction?
        var applied = false
        var dismissed = false
        var error: String?
    }

    private(set) var turns: [Turn] = []
    private(set) var sending = false

    static let systemPrompt = """
        You are uSentry's network assistant for a UniFi Network console. You answer questions about the network \
        and you can propose changes. You never change anything yourself: the person reviews and applies every change.

        Reply with ONE JSON object and nothing else, in one of these shapes:
        {"reply": "<short answer>", "action": null}
        {"reply": "<short answer>", "action": {"type": "create_policy", "name": "<name>", "action_type": "BLOCK" or "ALLOW", "source_zone": "<zone name>", "destination_zone": "<zone name>", "ip_version": "IPV4_AND_IPV6", "logging": false}}
        {"reply": "<short answer>", "action": {"type": "set_policy_enabled", "policy": "<policy name or id>", "enabled": true}}
        {"reply": "<short answer>", "action": {"type": "set_policy_logging", "policy": "<policy name or id>", "logging": true}}

        Rules: only those three action types exist. System-defined and derived policies cannot be changed (the \
        console refuses it). Use zone names exactly as listed in the context. Keep `reply` short and plain.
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
            turns[index].action = parsed.action
        } catch {
            turns[index].error = error.localizedDescription
        }
    }

    /// Applies the proposal after the person pressed Apply; reloads the store on success.
    func apply(_ id: UUID, store: UniFiStore) async {
        guard let index = turns.firstIndex(where: { $0.id == id }), let action = turns[index].action else { return }
        var ok = false
        switch action {
        case .createPolicy(let p):
            let zoneID = { (name: String) in
                store.zones.first { $0.name.caseInsensitiveCompare(name) == .orderedSame }?.id
            }
            guard let source = zoneID(p.sourceZone), let destination = zoneID(p.destinationZone) else {
                turns[index].error = "Unknown zone: \(p.sourceZone) → \(p.destinationZone)."
                return
            }
            ok = await store.createPolicy(
                name: p.name, actionType: p.actionType, sourceZoneId: source, destinationZoneId: destination,
                ipVersion: p.ipVersion, logging: p.logging)
        case .setPolicyEnabled(let name, let enabled):
            guard let policy = findPolicy(name, in: store) else {
                turns[index].error = "No policy named “\(name)”."
                return
            }
            ok = await store.setPolicyEnabled(policy, enabled: enabled)
        case .setPolicyLogging(let name, let logging):
            guard let policy = findPolicy(name, in: store) else {
                turns[index].error = "No policy named “\(name)”."
                return
            }
            ok = await store.setPolicyLogging(policy, enabled: logging)
        }
        if ok {
            turns[index].applied = true
            turns[index].error = nil
        } else {
            turns[index].error = store.writeError ?? "The change was not applied."
        }
    }

    func dismiss(_ id: UUID) {
        if let index = turns.firstIndex(where: { $0.id == id }) { turns[index].dismissed = true }
    }

    private func findPolicy(_ name: String, in store: UniFiStore) -> UniFiFirewallPolicy? {
        store.policies.first { $0.id == name || $0.name.caseInsensitiveCompare(name) == .orderedSame }
    }

    /// A compact description of the network the model can reason about.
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
