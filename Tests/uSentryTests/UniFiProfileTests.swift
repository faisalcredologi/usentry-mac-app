import XCTest

@testable import uSentry

final class UniFiProfileTests: XCTestCase {
    func testStoredRoundTrip() throws {
        let first = UniFiProfile(address: "https://192.168.1.1", key: "KEY-ONE", name: "Greenbrier UDM PRO")
        let second = UniFiProfile(address: "https://10.0.0.1", key: "KEY-TWO", name: nil)
        let data = try JSONEncoder().encode(UniFiProfile.Stored([first, second]))
        let back = try JSONDecoder().decode(UniFiProfile.Stored.self, from: data).list
        XCTAssertEqual(back, [first, second])
    }

    func testIdentityIgnoresAddressTyping() {
        XCTAssertEqual(UniFiProfile(address: "https://192.168.1.1", key: "k").id, "192.168.1.1")
        XCTAssertEqual(UniFiProfile(address: "https://192.168.1.1/", key: "k").id, "192.168.1.1")
        XCTAssertEqual(UniFiProfile(address: "https://192.168.1.1:443", key: "k").id, "192.168.1.1")
        XCTAssertEqual(UniFiProfile(address: "https://192.168.1.1:8443", key: "k").id, "192.168.1.1:8443")
    }

    func testTitlePrefersName() {
        XCTAssertEqual(UniFiProfile(address: "https://192.168.1.1", key: "k", name: "UDM").title, "UDM")
        XCTAssertEqual(UniFiProfile(address: "https://192.168.1.1", key: "k", name: nil).title, "192.168.1.1")
    }
}
