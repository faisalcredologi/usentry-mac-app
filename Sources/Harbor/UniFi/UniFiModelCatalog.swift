import Foundation

/// The model dropdown options for a provider: live lists where the provider exposes one, curated otherwise.
enum AIModelCatalog {
    /// Curated names when there is no live list (or the machine is offline).
    static func suggested(_ provider: AIProvider, _ mode: AIAuthMode) -> [String] {
        switch provider {
        case .ollamaCloud:
            return [
                "gpt-oss:120b-cloud", "deepseek-v4.1-pro:cloud", "kimi-k3:cloud", "glm-5.3:cloud",
                "qwen3.5:397b-cloud", "minimax-m3:cloud", "deepseek-v4.1-flash:1214-cloud",
            ]
        case .gemini:
            return ["gemini-2.5-flash", "gemini-2.5-pro", "gemini-2.5-flash-lite"]
        case .chatgpt:
            return mode == .oauth ? ["gpt-6-astra", "gpt-6-sol"] : ["gpt-4.1-mini", "gpt-4.1"]
        case .claude:
            return [
                "claude-haiku-4-5-20251001", "claude-sonnet-5-6", "claude-opus-5-6", "claude-sonnet-5-5",
                "claude-opus-5-5", "claude-fable-5-2", "claude-haiku-5-5", "claude-opus-4-6",
            ]
        case .local, .prime:
            return []
        }
    }

    /// The list for the dropdown: fetched when the provider has a models endpoint, curated otherwise.
    static func fetch(_ provider: AIProvider, mode: AIAuthMode, credential: OAuthCredential?) async -> [String] {
        switch provider {
        case .local:
            let names = await get("http://127.0.0.1:11434/api/tags")
            return names.isEmpty ? suggested(provider, mode) : names
        case .prime:
            let names = await get("http://127.0.0.1:18092/v1/models")
            return names.isEmpty ? suggested(provider, mode) : names
        case .claude where mode == .oauth:
            guard let credential else { return suggested(provider, mode) }
            let names = await get(
                "https://api.anthropic.com/v1/models?limit=100",
                headers: [
                    "Authorization": "Bearer " + credential.accessToken, "anthropic-version": "2023-06-01",
                    "anthropic-beta": "oauth-2025-04-20",
                ])
            return names.isEmpty ? suggested(provider, mode) : names
        case .gemini where mode == .oauth:
            guard let credential else { return suggested(provider, mode) }
            let names = await get(
                "https://generativelanguage.googleapis.com/v1beta/models?pageSize=100",
                headers: ["Authorization": "Bearer " + credential.accessToken], strip: "models/")
            return names.isEmpty ? suggested(provider, mode) : names
        default:
            return suggested(provider, mode)
        }
    }

    /// GETs a JSON model list: Ollama `models[].name`, OpenAI/Anthropic `data[].id`, Gemini `models[].name`.
    private static func get(_ urlString: String, headers: [String: String] = [:], strip: String = "") async -> [String] {
        guard let url = URL(string: urlString) else { return [] }
        var request = URLRequest(url: url)
        request.timeoutInterval = 5
        for (key, value) in headers { request.setValue(value, forHTTPHeaderField: key) }
        guard let (data, response) = try? await URLSession.shared.data(for: request),
            (response as? HTTPURLResponse)?.statusCode ?? 0 == 200,
            let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else { return [] }
        var names = parse(root)
        if !strip.isEmpty { names = names.map { $0.hasPrefix(strip) ? String($0.dropFirst(strip.count)) : $0 } }
        return names
    }

    /// Pure parser, used by the tests.
    static func parse(_ root: [String: Any]) -> [String] {
        if let models = root["models"] as? [[String: Any]] {
            return models.compactMap { $0["name"] as? String ?? $0["id"] as? String }
        }
        if let data = root["data"] as? [[String: Any]] {
            return data.compactMap { $0["id"] as? String }
        }
        return []
    }
}
