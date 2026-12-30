import XCTest

@testable import uSentry

final class UniFiOAuthTests: XCTestCase {
    func testPKCEMatchesRFC7636Vector() {
        let pkce = PKCE(verifier: "dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk")
        XCTAssertEqual(pkce.challenge, "E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM")
    }

    func testAuthorizeURLCarriesPKCEAndClient() throws {
        let spec = try XCTUnwrap(AIProvider.chatgpt.oauthSpec)
        let pkce = PKCE(verifier: "dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk")
        let url = spec.authorizeURL(pkce: pkce, state: "st")
        let q = Dictionary(
            uniqueKeysWithValues: (URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []).map {
                ($0.name, $0.value ?? "")
            })
        XCTAssertEqual(url.host, "auth.openai.com")
        XCTAssertEqual(q["client_id"], "app_EMoamEEZ73f0CkXaXp7hrann")
        XCTAssertEqual(q["code_challenge_method"], "S256")
        XCTAssertEqual(q["code_challenge"], pkce.challenge)
        XCTAssertEqual(q["scope"], "openid profile email offline_access")
        XCTAssertEqual(q["state"], "st")
    }

    func testTokenRequestIsFormEncoded() throws {
        let spec = try XCTUnwrap(AIProvider.claude.oauthSpec)
        let pkce = PKCE(verifier: "verifier-123")
        let request = spec.tokenRequest(code: "abc", pkce: pkce, state: "s")
        let body = String(data: try XCTUnwrap(request.httpBody), encoding: .utf8) ?? ""
        XCTAssertEqual(request.httpMethod, "POST")
        XCTAssertTrue(request.url!.absoluteString.contains("console.anthropic.com"))
        XCTAssertTrue(body.contains("grant_type=authorization_code"), body)
        XCTAssertTrue(body.contains("code=abc"), body)
        XCTAssertTrue(body.contains("code_verifier=verifier-123"), body)
        XCTAssertTrue(body.contains("client_id=9d1c250a"), body)
    }

    func testResponsesSSEParser() {
        let data = Data(
            """
            event: response.created
            data: {"type":"response.created","response":{"id":"r"}}

            event: response.output_text.delta
            data: {"type":"response.output_text.delta","delta":"o"}

            event: response.output_text.delta
            data: {"type":"response.output_text.delta","delta":"k"}

            event: response.completed
            data: {"type":"response.completed","response":{"output":[{"type":"message","content":[{"type":"output_text","text":"ok"}]}]}}

            """.utf8)
        XCTAssertEqual(AIClient.textFromResponsesSSE(data), "ok")
    }

    func testClaudeAndGeminiParsers() throws {
        let claude = Data(#"{"content":[{"type":"text","text":"hello"},{"type":"text","text":"!"}]}"#.utf8)
        XCTAssertEqual(try AIClient.textFromClaude(claude), "hello!")
        let gemini = Data(#"{"candidates":[{"content":{"parts":[{"text":"hi"}]}}]}"#.utf8)
        XCTAssertEqual(try AIClient.textFromGemini(gemini), "hi")
    }

    func testModelCatalogParsesBothShapes() {
        XCTAssertEqual(
            AIModelCatalog.parse(["models": [["name": "qwen3:4b"], ["name": "qwen3-embedding:0.6b"]]]),
            ["qwen3:4b", "qwen3-embedding:0.6b"])
        XCTAssertEqual(
            AIModelCatalog.parse(["data": [["id": "qwen4-35b-mlx4"], ["id": "qwen4-35b"]]]),
            ["qwen4-35b-mlx4", "qwen4-35b"])
        XCTAssertEqual(AIModelCatalog.parse(["nothing": 1]), [])
    }

    func testModelCatalogCuratedLists() {
        XCTAssertTrue(AIModelCatalog.suggested(.chatgpt, .oauth).contains("gpt-6-astra"))
        XCTAssertTrue(AIModelCatalog.suggested(.chatgpt, .apiKey).contains("gpt-4.1-mini"))
        XCTAssertTrue(AIModelCatalog.suggested(.claude, .oauth).contains("claude-haiku-4-5-20251001"))
        XCTAssertTrue(AIModelCatalog.suggested(.ollamaCloud, .apiKey).contains("gpt-oss:120b-cloud"))
        XCTAssertTrue(AIModelCatalog.suggested(.gemini, .apiKey).contains("gemini-2.5-flash"))
        XCTAssertTrue(AIModelCatalog.suggested(.local, .apiKey).isEmpty)
    }

    func testSelectingProviderMatchesAuthModeAndModel() {
        let base = AISettings()
        let claude = base.selecting(.claude, hasCredential: true)
        XCTAssertEqual(claude.provider, .claude)
        XCTAssertEqual(claude.authMode, .oauth)
        XCTAssertEqual(claude.model, "claude-haiku-4-5-20251001")
        let chatgpt = base.selecting(.chatgpt, hasCredential: true)
        XCTAssertEqual(chatgpt.authMode, .oauth)
        XCTAssertEqual(chatgpt.model, "gpt-6.3-astra")
        let keyed = base.selecting(.chatgpt, hasCredential: false)
        XCTAssertEqual(keyed.authMode, .apiKey)
        XCTAssertEqual(keyed.model, "gpt-4.1-mini")
        let prime = base.selecting(.prime, hasCredential: false)
        XCTAssertEqual(prime.model, "qwen4-35b-mlx4")
        XCTAssertEqual(prime.endpoint, "http://127.0.0.1:18092/v1")
    }

    func testAuthModeSwitchMovesTheDefaultModel() {
        let apiKey = AISettings(
            provider: .chatgpt, endpoint: AIProvider.chatgpt.endpoint, model: "gpt-4.1-mini", authMode: .apiKey)
        XCTAssertEqual(apiKey.withAuthMode(.oauth).model, "gpt-6.3-astra")
        XCTAssertEqual(apiKey.withAuthMode(.oauth).authMode, .oauth)
        let custom = AISettings(
            provider: .chatgpt, endpoint: AIProvider.chatgpt.endpoint, model: "my-model", authMode: .apiKey)
        XCTAssertEqual(custom.withAuthMode(.oauth).model, "my-model")
        XCTAssertEqual(apiKey.withAuthMode(.oauth).withAuthMode(.apiKey).model, "gpt-4.1-mini")
    }

    func testGeminiClientPairParsing() {
        let sample = "x={client_id:'123456789012-abcdefghijklmnopqrstuvwxyz012345.apps.googleusercontent.com',client_secret:'GOCSPX-abcDEF123_-'}"
        let pair = OAuthClientConfig.pairs(in: sample)
        XCTAssertEqual(pair?.id, "123456789012-abcdefghijklmnopqrstuvwxyz012345.apps.googleusercontent.com")
        XCTAssertEqual(pair?.secret, "GOCSPX-abcDEF123_-")
        XCTAssertNil(OAuthClientConfig.pairs(in: "no client here"))
    }

    func testGeminiClientFromInstalledCLI() throws {
        try XCTSkipUnless(
            FileManager.default.fileExists(atPath: "/opt/homebrew/Cellar/gemini-cli"), "Gemini CLI not installed here")
        let pair = try XCTUnwrap(OAuthClientConfig.gemini(), "no Gemini client found in the installed CLI")
        XCTAssertTrue(pair.id.hasSuffix("apps.googleusercontent.com"))
        XCTAssertTrue(pair.secret.hasPrefix("GOCSPX-"))
    }

    func testTokenResponseReadsAccountFromIDToken() throws {
        let payload = #"{"https://api.openai.com/auth":{"chatgpt_account_id":"acct-42"}}"#
        let b64 = Data(payload.utf8).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
        let idToken = "e30." + b64 + ".sig"
        let json = #"{"access_token":"at","refresh_token":"rt","expires_in":3600,"id_token":"\#(idToken)"}"#
        let credential = try OAuthTokenResponse.credential(from: Data(json.utf8), provider: .chatgpt)
        XCTAssertEqual(credential.accessToken, "at")
        XCTAssertEqual(credential.refreshToken, "rt")
        XCTAssertEqual(credential.accountID, "acct-42")
        XCTAssertNotNil(credential.expiresAt)
    }

    func testImportParsers() throws {
        let codex = Data(
            #"{"auth_mode":"chatgpt","tokens":{"access_token":"aa","refresh_token":"rr","account_id":"acct-1","id_token":"x"}}"#
                .utf8)
        let tmp = FileManager.default.temporaryDirectory.appendingPathComponent("codex-auth-\\(UUID().uuidString).json")
        try codex.write(to: tmp)
        defer { try? FileManager.default.removeItem(at: tmp) }
        let imported = try XCTUnwrap(OAuthImport.codexCredential(from: tmp))
        XCTAssertEqual(imported.accessToken, "aa")
        XCTAssertEqual(imported.accountID, "acct-1")

        let claude = Data(
            #"{"claudeAiOauth":{"accessToken":"ca","refreshToken":"cr","expiresAt":1798568548147,"subscriptionType":"max"}}"#
                .utf8)
        let claudeCred = try XCTUnwrap(OAuthImport.claudeCredential(from: claude))
        XCTAssertEqual(claudeCred.accessToken, "ca")
        XCTAssertEqual(claudeCred.label, "Claude Code · max")
        XCTAssertNotNil(claudeCred.expiresAt)
    }

    func testOAuthChatGPTRequestShape() async throws {
        final class Seen: @unchecked Sendable { var request: URLRequest? }
        let seen = Seen()
        let settings = AISettings(
            provider: .chatgpt, endpoint: AIProvider.chatgpt.endpoint, model: "gpt-6-astra", authMode: .oauth)
        let client = try AIClient(
            settings: settings, credential: OAuthCredential(accessToken: "tok", accountID: "acct"), send: { request in
                seen.request = request
                let sse = "event: response.output_text.delta\ndata: {\"type\":\"response.output_text.delta\",\"delta\":\"ok\"}\n\n"
                return (Data(sse.utf8), HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!)
            })
        let out = try await client.chat(system: "sys", user: "hello")
        XCTAssertEqual(out, "ok")
        XCTAssertEqual(seen.request?.url?.host, "chatgpt.com")
        XCTAssertEqual(seen.request?.value(forHTTPHeaderField: "Authorization"), "Bearer tok")
        XCTAssertEqual(seen.request?.value(forHTTPHeaderField: "chatgpt-account-id"), "acct")
        let body = try JSONSerialization.jsonObject(with: try XCTUnwrap(seen.request?.httpBody)) as? [String: Any]
        XCTAssertEqual(body?["model"] as? String, "gpt-6-astra")
        XCTAssertEqual(body?["instructions"] as? String, "sys")
    }

    func testOAuthClaudeRequestShape() async throws {
        final class Seen: @unchecked Sendable { var request: URLRequest? }
        let seen = Seen()
        let settings = AISettings(
            provider: .claude, endpoint: AIProvider.claude.endpoint, model: "claude-sonnet-5-6", authMode: .oauth)
        let client = try AIClient(
            settings: settings, credential: OAuthCredential(accessToken: "ctok"), send: { request in
                seen.request = request
                return (Data(#"{"content":[{"type":"text","text":"ok"}]}"#.utf8),
                        HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!)
            })
        let out = try await client.chat(system: "sys", user: "hello")
        XCTAssertEqual(out, "ok")
        XCTAssertEqual(seen.request?.url?.absoluteString, "https://api.anthropic.com/v1/messages")
        XCTAssertEqual(seen.request?.value(forHTTPHeaderField: "anthropic-beta"), "oauth-2025-04-20")
        XCTAssertEqual(seen.request?.value(forHTTPHeaderField: "anthropic-version"), "2023-06-01")
        XCTAssertEqual(seen.request?.value(forHTTPHeaderField: "Authorization"), "Bearer ctok")
        let body = try JSONSerialization.jsonObject(with: try XCTUnwrap(seen.request?.httpBody)) as? [String: Any]
        let system = body?["system"] as? [[String: String]]
        XCTAssertEqual(system?.first?["text"], "You are Claude Code, Anthropic's official CLI for Claude.")
        XCTAssertEqual(system?.last?["text"], "sys")
    }
}
