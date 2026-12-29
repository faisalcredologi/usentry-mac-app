import XCTest

@testable import Harbor

private final class Seen: @unchecked Sendable {
    var request: URLRequest?
}

private func answer(_ code: Int, _ request: URLRequest) -> (Data, HTTPURLResponse) {
    (Data("{}".utf8), HTTPURLResponse(url: request.url!, statusCode: code, httpVersion: nil, headerFields: nil)!)
}

final class UniFiClientTests: XCTestCase {
    private let base = URL(string: "https://192.168.1.1/proxy/network/integration")!

    func testGetSendsAPIKeyAndBuildsPath() async throws {
        let seen = Seen()
        let client = UniFiClient(base: base, key: "TESTKEY") { request in
            seen.request = request
            return answer(200, request)
        }
        _ = try await client.get("v1/sites")
        XCTAssertEqual(seen.request?.value(forHTTPHeaderField: "X-API-Key"), "TESTKEY")
        XCTAssertEqual(seen.request?.value(forHTTPHeaderField: "Accept"), "application/json")
        XCTAssertEqual(seen.request?.httpMethod, "GET")
        XCTAssertEqual(seen.request?.url?.absoluteString, "https://192.168.1.1/proxy/network/integration/v1/sites")
    }

    func testQueryItemsAreAppended() async throws {
        let seen = Seen()
        let client = UniFiClient(base: base, key: "K") { request in
            seen.request = request
            return answer(200, request)
        }
        _ = try await client.get("v1/sites/abc/devices", query: [URLQueryItem(name: "limit", value: "50")])
        XCTAssertEqual(
            seen.request?.url?.absoluteString,
            "https://192.168.1.1/proxy/network/integration/v1/sites/abc/devices?limit=50")
    }

    func testNonSuccessThrows() async {
        let client = UniFiClient(base: base, key: "K") { request in answer(401, request) }
        do {
            _ = try await client.get("v1/sites")
            XCTFail("Expected an error")
        } catch let error as UniFiError {
            XCTAssertTrue(error.message.contains("401"), error.message)
        } catch {
            XCTFail("Unexpected error \(error)")
        }
    }
}
