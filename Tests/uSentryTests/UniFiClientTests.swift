import XCTest

@testable import uSentry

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

    func testIntegrationBaseFromConsoleAddress() throws {
        XCTAssertEqual(
            try UniFiClient.integrationBase("https://192.168.1.1").absoluteString,
            "https://192.168.1.1/proxy/network/integration")
        XCTAssertEqual(
            try UniFiClient.integrationBase("https://192.168.1.1:8443").absoluteString,
            "https://192.168.1.1:8443/proxy/network/integration")
        XCTAssertEqual(
            try UniFiClient.integrationBase("https://192.168.1.1/").absoluteString,
            "https://192.168.1.1/proxy/network/integration")
    }

    func testIntegrationBaseRejectsBadAddresses() {
        for address in ["http://192.168.1.1", "https://192.168.1.1/admin", "192.168.1.1", "https://u:p@192.168.1.1", ""] {
            XCTAssertThrowsError(try UniFiClient.integrationBase(address), address)
        }
    }

    func testPatchSendsJSONBodyAndMethod() async throws {
        final class Seen: @unchecked Sendable { var request: URLRequest? }
        let seen = Seen()
        let client = UniFiClient(base: base, key: "K") { request in
            seen.request = request
            return answer(200, request)
        }
        _ = try await client.patch("v1/sites/s1/firewall/policies/p1", ["enabled": false])
        XCTAssertEqual(seen.request?.httpMethod, "PATCH")
        XCTAssertEqual(seen.request?.value(forHTTPHeaderField: "Content-Type"), "application/json")
        let body = try XCTUnwrap(seen.request?.httpBody)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Bool])
        XCTAssertEqual(json["enabled"], false)
    }

    func testErrorsIncludeServerDetail() async {
        let client = UniFiClient(base: base, key: "K") { request in
            (Data(#"{"code":"INVALID","message":"policy not found"}"#.utf8),
             HTTPURLResponse(url: request.url!, statusCode: 404, httpVersion: nil, headerFields: nil)!)
        }
        do {
            _ = try await client.patch("v1/sites/s1/firewall/policies/x", ["enabled": true])
            XCTFail("Expected an error")
        } catch let error as UniFiError {
            XCTAssertTrue(error.message.contains("404"), error.message)
            XCTAssertTrue(error.message.contains("policy not found"), error.message)
        } catch {
            XCTFail("Unexpected error \(error)")
        }
    }
}
