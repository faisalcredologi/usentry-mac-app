import XCTest

@testable import uSentry

final class UniFiModelsTests: XCTestCase {
    private func fixture(_ name: String) throws -> Data {
        let url = try XCTUnwrap(
            Bundle.module.url(forResource: name, withExtension: "json", subdirectory: "Fixtures/unifi"),
            "Missing fixture \(name).json")
        return try Data(contentsOf: url)
    }

    func testSites() throws {
        let page = try JSONDecoder().decode(UniFiPage<UniFiSite>.self, from: fixture("sites"))
        XCTAssertEqual(page.count, 1)
        XCTAssertEqual(page.data.count, 1)
        XCTAssertEqual(page.data[0].internalReference, "default")
        XCTAssertFalse(page.data[0].name.isEmpty)
    }

    func testWANs() throws {
        let page = try JSONDecoder().decode(UniFiPage<UniFiWAN>.self, from: fixture("wans"))
        XCTAssertEqual(page.count, 2)
        XCTAssertEqual(page.data.count, 2)
        XCTAssertFalse(page.data[0].name.isEmpty)
    }

    func testDevices() throws {
        let page = try JSONDecoder().decode(UniFiPage<UniFiDevice>.self, from: fixture("devices"))
        XCTAssertEqual(page.count, 16)
        XCTAssertEqual(page.data.count, 16)
        let first = page.data[0]
        XCTAssertEqual(first.state, "ONLINE")
        XCTAssertFalse(first.model.isEmpty)
        XCTAssertNotNil(first.macAddress)
        XCTAssertNotNil(first.features)
        XCTAssertNotNil(first.interfaces)
        XCTAssertTrue(page.data.contains { $0.state == "ONLINE" })
    }

    func testClients() throws {
        let page = try JSONDecoder().decode(UniFiPage<UniFiClientInfo>.self, from: fixture("clients"))
        XCTAssertEqual(page.count, 26)
        XCTAssertEqual(page.data.count, 26)
        XCTAssertNotNil(page.data.first?.ipAddress)
        XCTAssertNotNil(page.data.first?.macAddress)
        XCTAssertNotNil(page.data.first?.type)
        // A Teleport VPN peer comes without an id; it still decodes and derives a stable key.
        let teleport = try XCTUnwrap(page.data.last)
        XCTAssertNil(teleport.clientID)
        XCTAssertEqual(teleport.type, "TELEPORT")
        XCTAssertFalse(teleport.id.isEmpty)
    }

    func testNetworks() throws {
        let page = try JSONDecoder().decode(UniFiPage<UniFiNetwork>.self, from: fixture("networks"))
        XCTAssertEqual(page.count, 2)
        XCTAssertNotNil(page.data.first?.vlanId)
        XCTAssertNotNil(page.data.first?.zoneId)
        XCTAssertTrue(page.data.contains { $0.isDefault == true })
    }

    func testWiFiBroadcasts() throws {
        let page = try JSONDecoder().decode(UniFiPage<UniFiWiFiBroadcast>.self, from: fixture("wifi_broadcasts"))
        XCTAssertEqual(page.count, 5)
        XCTAssertNotNil(page.data.first?.securityConfiguration?.type)
        XCTAssertNotNil(page.data.first?.broadcastingFrequenciesGHz)
    }

    func testFirewallPolicies() throws {
        let page = try JSONDecoder().decode(UniFiPage<UniFiFirewallPolicy>.self, from: fixture("firewall_policies"))
        XCTAssertEqual(page.count, 25)
        let first = page.data[0]
        XCTAssertNotNil(first.action.type)
        XCTAssertNotNil(first.index)
        XCTAssertNotNil(first.source?.zoneId)
        XCTAssertTrue(page.data.contains { $0.enabled })
        XCTAssertTrue(page.data.contains { $0.action.type == "BLOCK" })
    }

    func testFirewallZones() throws {
        let page = try JSONDecoder().decode(UniFiPage<UniFiFirewallZone>.self, from: fixture("firewall_zones"))
        XCTAssertEqual(page.count, 6)
        XCTAssertEqual(page.data.count, 6)
        XCTAssertTrue(page.data.allSatisfy { !$0.name.isEmpty })
    }
}
