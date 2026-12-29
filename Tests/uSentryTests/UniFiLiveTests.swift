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
}
