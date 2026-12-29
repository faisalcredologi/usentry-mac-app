import XCTest

@testable import uSentry

final class UniFiTrustTests: XCTestCase {
    func testFirstCertificateIsPinned() {
        XCTAssertEqual(UniFiTrust.decide(stored: nil, seen: Data([1, 2, 3])), .pin(Data([1, 2, 3])))
    }

    func testMatchingCertificateIsAccepted() {
        let digest = Data([9, 9, 9])
        XCTAssertEqual(UniFiTrust.decide(stored: digest, seen: digest), .accept)
    }

    func testChangedCertificateIsRefused() {
        XCTAssertEqual(UniFiTrust.decide(stored: Data([1]), seen: Data([2])), .refuse)
    }

    func testNoCertificateIsRefused() {
        XCTAssertEqual(UniFiTrust.decide(stored: nil, seen: nil), .refuse)
    }
}

final class UniFiPageTests: XCTestCase {
    func testMissingDataDecodesToEmpty() throws {
        let page = try JSONDecoder().decode(UniFiPage<UniFiSite>.self, from: Data(#"{"count":0,"totalCount":0}"#.utf8))
        XCTAssertEqual(page.data, [])
        XCTAssertEqual(page.count, 0)
    }

    func testNullDataDecodesToEmpty() throws {
        let page = try JSONDecoder().decode(UniFiPage<UniFiSite>.self, from: Data(#"{"data":null}"#.utf8))
        XCTAssertEqual(page.data.count, 0)
    }
}
