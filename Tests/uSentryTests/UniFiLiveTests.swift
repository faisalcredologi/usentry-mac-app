import XCTest

@testable import uSentry

/// Live checks against a real console. Skipped unless `USENTRY_LIVE_ADDRESS` and `USENTRY_LIVE_KEY` are set,
/// so the normal test run never touches the network or the Keychain.
final class UniFiLiveTests: XCTestCase {
    private func live() throws -> (String, String) {
        let env = ProcessInfo.processInfo.environment
        guard let address = env["USENTRY_LIVE_ADDRESS"], let key = env["USENTRY_LIVE_KEY"] else {
            throw XCTSkip("Set USENTRY_LIVE_ADDRESS and USENTRY_LIVE_KEY to run the live check.")
        }
        return (address, key)
    }

    func testSitesThroughPinnedTLS() async throws {
        let (address, key) = try live()
        let client = try UniFiClient(address: address, key: key)
        let sites: [UniFiSite] = try await client.getAll("v1/sites")
        XCTAssertFalse(sites.isEmpty, "The console returned no sites")
        if let host = client.base.host() { UniFiTrust.forget(host: host) }
    }

    @MainActor
    func testStoreLoadsEverySection() async throws {
        let (address, key) = try live()
        let store = UniFiStore(client: try UniFiClient(address: address, key: key))
        await store.load()
        XCTAssertNil(store.error, store.error ?? "")
        XCTAssertNotNil(store.site)
        XCTAssertFalse(store.wans.isEmpty)
        XCTAssertFalse(store.devices.isEmpty)
        XCTAssertFalse(store.clients.isEmpty, "clients failed to decode")
        XCTAssertFalse(store.networks.isEmpty)
        XCTAssertFalse(store.wifi.isEmpty)
        XCTAssertFalse(store.policies.isEmpty)
        XCTAssertFalse(store.zones.isEmpty)
        XCTAssertGreaterThan(store.onlineDevices, 0)
        if let host = store.client.base.host() { UniFiTrust.forget(host: host) }
    }

    @MainActor
    func testDeviceDetailDecodes() async throws {
        let (address, key) = try live()
        let store = UniFiStore(client: try UniFiClient(address: address, key: key))
        await store.load()
        let device = try XCTUnwrap(store.devices.first)
        let (detail, stats) = try await store.deviceDetail(device)
        XCTAssertEqual(detail.id, device.id)
        XCTAssertNotNil(detail.model)
        XCTAssertNotNil(stats?.uptimeSec)
        if let host = store.client.base.host() { UniFiTrust.forget(host: host) }
    }

    /// PATCH the current logging value back — a real write that changes nothing.
    @MainActor
    func testLoggingNoOpPatch() async throws {
        let (address, key) = try live()
        let store = UniFiStore(client: try UniFiClient(address: address, key: key))
        await store.load()
        let policy = try XCTUnwrap(store.policies.first { $0.isConfigurable })
        let ok = await store.setPolicyLogging(policy, enabled: policy.loggingEnabled ?? false)
        XCTAssertTrue(ok, store.writeError ?? "")
        if let host = store.client.base.host() { UniFiTrust.forget(host: host) }
    }

    /// A system-defined policy must be refused locally, without sending a request.
    @MainActor
    func testManagedPolicyIsRefused() async throws {
        let (address, key) = try live()
        let store = UniFiStore(client: try UniFiClient(address: address, key: key))
        await store.load()
        if let policy = store.policies.first(where: { !$0.isUserDefined }) {
            let ok = await store.setPolicyEnabled(policy, enabled: !policy.enabled)
            XCTAssertFalse(ok)
            XCTAssertTrue((store.writeError ?? "").contains("managed by UniFi"), store.writeError ?? "")
        }
        if let host = store.client.base.host() { UniFiTrust.forget(host: host) }
    }

    /// Live AI check with a local Ollama model (set USENTRY_LIVE_AI_MODEL, e.g. qwen3:4b).
    @MainActor
    func testAssistantWithLocalModel() async throws {
        guard let model = ProcessInfo.processInfo.environment["USENTRY_LIVE_AI_MODEL"], !model.isEmpty else {
            throw XCTSkip("Set USENTRY_LIVE_AI_MODEL to run the live AI check.")
        }
        let (address, key) = try live()
        let store = UniFiStore(client: try UniFiClient(address: address, key: key))
        await store.load()
        let assistant = AIAssistant()
        let ai = try AIClient(settings: AISettings(endpoint: "http://127.0.0.1:11434", model: model))
        await assistant.send("How many devices are online? Reply briefly.", store: store, client: ai)
        let turn = try XCTUnwrap(assistant.turns.first)
        XCTAssertNil(turn.error, turn.error ?? "")
        XCTAssertFalse(turn.reply.isEmpty, "empty reply from \(model)")
        if let host = store.client.base.host() { UniFiTrust.forget(host: host) }
    }

    /// The local model should answer with the JSON proposal shape (parsed, never applied).
    @MainActor
    func testAssistantProposesPolicy() async throws {
        guard let model = ProcessInfo.processInfo.environment["USENTRY_LIVE_AI_MODEL"], !model.isEmpty else {
            throw XCTSkip("Set USENTRY_LIVE_AI_MODEL to run the live AI check.")
        }
        let (address, key) = try live()
        let store = UniFiStore(client: try UniFiClient(address: address, key: key))
        await store.load()
        let assistant = AIAssistant()
        let ai = try AIClient(settings: AISettings(endpoint: "http://127.0.0.1:11434", model: model))
        await assistant.send(
            "Propose a firewall policy named Block Test that blocks traffic from the Internal zone to the External zone.",
            store: store, client: ai)
        let turn = try XCTUnwrap(assistant.turns.first)
        XCTAssertNil(turn.error, turn.error ?? "")
        XCTAssertFalse(turn.proposals.isEmpty, "no proposal parsed from reply: \(turn.reply.prefix(200))")
        if let host = store.client.base.host() { UniFiTrust.forget(host: host) }
    }

    /// The traffic sections load from the console's classic/v2 API with the same key.
    @MainActor
    func testTrafficLive() async throws {
        let (address, key) = try live()
        let store = UniFiStore(client: try UniFiClient(address: address, key: key))
        await store.load()
        XCTAssertNotNil(store.traffic, store.error ?? "no traffic summary")
        XCTAssertGreaterThan(store.traffic?.downloadBytes ?? 0, 0)
        XCTAssertNotNil(store.health)
        XCTAssertFalse(store.speedtests.isEmpty)
        XCTAssertGreaterThan(store.dpiApps.count, 100)
        if let host = store.client.base.host() { UniFiTrust.forget(host: host) }
    }

    /// OAuth adapters against the real endpoints, using the CLIs' existing sign-ins
    /// (set USENTRY_LIVE_OAUTH=1). ChatGPT uses the codex token, Claude the Claude Code keychain item.
    func testOAuthAdaptersLive() async throws {
        guard ProcessInfo.processInfo.environment["USENTRY_LIVE_OAUTH"] == "1" else {
            throw XCTSkip("Set USENTRY_LIVE_OAUTH=1 to run the OAuth adapter checks.")
        }
        if let codex = OAuthImport.codexCredential() {
            let settings = AISettings(
                provider: .chatgpt, endpoint: AIProvider.chatgpt.endpoint, model: "gpt-6-astra", authMode: .oauth)
            let client = try AIClient(settings: settings, credential: codex)
            let reply = try await client.chat(system: "Reply with one word.", user: "say ok")
            XCTAssertFalse(reply.isEmpty)
        }
        if let claude = OAuthImport.claudeCredential() {
            let settings = AISettings(
                provider: .claude, endpoint: AIProvider.claude.endpoint, model: "claude-haiku-4-5-20251001",
                authMode: .oauth)
            let client = try AIClient(settings: settings, credential: claude)
            let reply = try await client.chat(system: "Reply with one word.", user: "say ok")
            XCTAssertFalse(reply.isEmpty)
        }
    }

    /// The Prime M5 tensorfold endpoint (tunnel 127.0.0.1:18092) answers qwen4-35b.
    func testPrimeModelLive() async throws {
        guard ProcessInfo.processInfo.environment["USENTRY_LIVE_PRIME"] == "1" else {
            throw XCTSkip("Set USENTRY_LIVE_PRIME=1 to check the Prime M5 model.")
        }
        let settings = AISettings(provider: .prime)
        let client = try AIClient(settings: settings)
        let reply = try await client.chat(system: "Reply with one word.", user: "say ok")
        XCTAssertFalse(reply.isEmpty)
    }
}
