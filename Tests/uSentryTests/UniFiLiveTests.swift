import XCTest

@testable import uSentry

/// Live check against a real console. Skipped unless `USENTRY_LIVE_ADDRESS` and `USENTRY_LIVE_KEY` are set,
/// so the normal test run never touches the network or the Keychain.
final class UniFiLiveTests: XCTestCase {
    func testSitesThroughPinnedTLS() async throws {
        let env = ProcessInfo.processInfo.environment
        guard let address = env["USENTRY_LIVE_ADDRESS"], let key = env["USENTRY_LIVE_KEY"] else {
            throw XCTSkip("Set USENTRY_LIVE_ADDRESS and USENTRY_LIVE_KEY to run the live check.")
        }
        let client = try UniFiClient(address: address, key: key)
        let sites: [UniFiSite] = try await client.getAll("v1/sites")
        XCTAssertFalse(sites.isEmpty, "The console returned no sites")
        if let host = client.base.host() { UniFiTrust.forget(host: host) }
    }
}
