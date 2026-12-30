import Foundation

/// The model dropdown options for a provider: the provider's own list when it can be fetched, curated otherwise.
enum AIModelCatalog {
    /// Curated names, used when the live list cannot be fetched.
    static func suggested(_ provider: AIProvider, _ mode: AIAuthMode) -> [String] {
        switch provider {
        case .ollamaCloud:
            return [
                "gpt-oss:120b-cloud", "deepseek-v4.1-pro:cloud", "kimi-k3:cloud", "glm-5.3:cloud",
                "qwen3.5:397b-cloud", "minimax-m3:cloud", "deepseek-v4.1-flash:1214-cloud",
            ]
        case .gemini:
            return ["gemini-3-flash-preview", "gemini-3-pro-preview", "gemini-2.5-flash", "gemini-2.5-pro"]
        case .chatgpt:
            return mode == .oauth
                ? [
                    "gpt-6.3-astra", "gpt-6.2-astra", "gpt-6.2-sol", "gpt-6.1-terra", "gpt-6.1-sol", "gpt-6-astra",
                    "gpt-6-sol", "gpt-6-luna", "gpt-reserve", "gpt-5.6-luna",
                ]
                : ["gpt-4.1-mini", "gpt-4.1"]
        case .claude:
            return [
                "claude-sonnet-5-6", "claude-opus-5-6", "claude-fable-5-2", "claude-haiku-5-5", "claude-sonnet-5-5",
                "claude-opus-5-5", "claude-fable-5-1", "claude-opus-5", "claude-sonnet-5", "claude-fable-5",
                "claude-opus-4-8", "claude-opus-4-7", "claude-sonnet-4-6", "claude-opus-4-6",
                "claude-opus-4-5-20251101", "claude-haiku-4-5-20251001",
            ]
        case .local, .prime:
            return []
        }
    }

    /// The list for the dropdown: fetched live when the provider exposes a models endpoint, curated otherwise.
    static func fetch(
        _ provider: AIProvider, mode: AIAuthMode, credential: OAuthCredential?, apiKey: String
    ) async -> [String] {
        switch provider {
        case .local:
            let names = await list("http://127.0.0.1:11434/api/tags")
            return names.isEmpty ? suggested(provider, mode) : names
        case .prime:
            let names = await list("http://127.0.0.1:18092/v1/models")
            return names.isEmpty ? suggested(provider, mode) : names
        case .ollamaCloud:
            // Ollama Cloud models are the `:cloud` entries of the local Ollama.
            let local = await list("http://127.0.0.1:11434/api/tags")
            let cloud = local.filter { $0.lowercased().contains("cloud") }
            return cloud.isEmpty ? suggested(provider, mode) : cloud
        case .chatgpt:
            if mode == .oauth {
                guard let credential else { return suggested(provider, mode) }
                var names = await chatGPTModels(credential)
                if names.isEmpty, let fresh = await OAuthRefresh.refresh(provider, credential: credential) {
                    names = await chatGPTModels(fresh)
                }
                return names.isEmpty ? suggested(provider, mode) : names
            }
            guard !apiKey.isEmpty else { return suggested(provider, mode) }
            let names = await list(
                "https://api.openai.com/v1/models", headers: ["Authorization": "Bearer " + apiKey])
            let chat = names.filter { $0.hasPrefix("gpt-") || $0.hasPrefix("o") }.sorted()
            return chat.isEmpty ? suggested(provider, mode) : chat
        case .claude:
            if mode == .oauth {
                guard let credential else { return suggested(provider, mode) }
                var names = await claudeModels(credential)
                if names.isEmpty, let fresh = await OAuthRefresh.refresh(provider, credential: credential) {
                    names = await claudeModels(fresh)
                }
                return names.isEmpty ? suggested(provider, mode) : names
            }
            guard !apiKey.isEmpty else { return suggested(provider, mode) }
            let names = await list(
                "https://api.anthropic.com/v1/models?limit=100",
                headers: ["x-api-key": apiKey, "anthropic-version": "2023-06-01"])
            return names.isEmpty ? suggested(provider, mode) : names
        case .gemini:
            let url = "https://generativelanguage.googleapis.com/v1beta/models?pageSize=100"
            if mode == .oauth {
                guard let credential else { return suggested(provider, mode) }
                var names = await list(
                    url, headers: ["Authorization": "Bearer " + credential.accessToken], strip: "models/")
                if names.isEmpty, let fresh = await OAuthRefresh.refresh(provider, credential: credential) {
                    names = await list(
                        url, headers: ["Authorization": "Bearer " + fresh.accessToken], strip: "models/")
                }
                return names.isEmpty ? suggested(provider, mode) : names
            }
            guard !apiKey.isEmpty else { return suggested(provider, mode) }
            let names = await list(url + "&key=" + apiKey, strip: "models/")
            return names.isEmpty ? suggested(provider, mode) : names
        }
    }

    // MARK: - Requests

    private static func chatGPTModels(_ credential: OAuthCredential) async -> [String] {
        var headers = ["Authorization": "Bearer " + credential.accessToken]
        if let account = credential.accountID { headers["chatgpt-account-id"] = account }
        let url = "https://chatgpt.com/backend-api/codex/models?client_version=" + codexClientVersion()
        return await list(url, headers: headers, key: "slug")
    }

    private static func claudeModels(_ credential: OAuthCredential) async -> [String] {
        await list(
            "https://api.anthropic.com/v1/models?limit=100",
            headers: [
                "Authorization": "Bearer " + credential.accessToken, "anthropic-version": "2023-06-01",
                "anthropic-beta": "oauth-2025-04-20",
            ])
    }

    /// GETs a JSON model list: Ollama `models[].name`, `data[].id`, `models[].slug`.
    private static func list(
        _ urlString: String, headers: [String: String] = [:], strip: String = "", key: String? = nil
    ) async -> [String] {
        guard let url = URL(string: urlString) else { return [] }
        var request = URLRequest(url: url)
        request.timeoutInterval = 8
        for (name, value) in headers { request.setValue(value, forHTTPHeaderField: name) }
        guard let (data, response) = try? await URLSession.shared.data(for: request),
            ((response as? HTTPURLResponse)?.statusCode ?? 0) == 200,
            let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else { return [] }
        var names = parse(root, key: key)
        if !strip.isEmpty { names = names.map { $0.hasPrefix(strip) ? String($0.dropFirst(strip.count)) : $0 } }
        return names
    }

    /// Pure parser, used by the tests.
    static func parse(_ root: [String: Any], key: String? = nil) -> [String] {
        if let models = root["models"] as? [[String: Any]] {
            let field = key ?? "name"
            return models.compactMap {
                $0[field] as? String ?? $0["name"] as? String ?? $0["id"] as? String ?? $0["slug"] as? String
            }
        }
        if let data = root["data"] as? [[String: Any]] {
            return data.compactMap { $0["id"] as? String }
        }
        return []
    }

    /// The Codex client version the ChatGPT models endpoint asks for (from the installed CLI, else a default).
    static func codexClientVersion() -> String {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        process.arguments = ["codex", "--version"]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        if (try? process.run()) != nil {
            process.waitUntilExit()
            let text = String(data: pipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
            // "codex-cli 0.171.0"
            if let version = text.split(separator: " ").last.map(String.init),
                let first = version.first, first.isNumber
            {
                let trimmed = version.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty { return trimmed }
            }
        }
        return "0.171.0"
    }
}
