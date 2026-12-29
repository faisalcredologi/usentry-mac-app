import XCTest

@testable import uSentry

@MainActor
final class UniFiConnectionTests: XCTestCase {
    private func stub(_ json: String, code: Int = 200) -> (String, String) throws -> UniFiClient {
        { _, key in
            UniFiClient(base: URL(string: "https://192.168.1.1/proxy/network/integration")!, key: key) { request in
                (Data(json.utf8), HTTPURLResponse(url: request.url!, statusCode: code, httpVersion: nil, headerFields: nil)!)
            }
        }
    }

    func testConnectedShowsSiteName() async {
        let model = UniFiConnectionModel(
            profile: UniFiProfile(address: "https://192.168.1.1", key: "K"),
            makeClient: stub(#"{"count":1,"data":[{"id":"x","name":"Default"}]}"#))
        await model.test()
        XCTAssertEqual(model.status, .connected(site: "Default"))
        XCTAssertTrue(model.isConnected)
    }

    func testFailedShowsHTTPStatus() async {
        let model = UniFiConnectionModel(
            profile: UniFiProfile(address: "https://192.168.1.1", key: "K"),
            makeClient: stub("{}", code: 401))
        await model.test()
        guard case .failed(let message) = model.status else {
            return XCTFail("Expected failed, got \(model.status)")
        }
        XCTAssertTrue(message.contains("401"), message)
    }

    func testBadAddressFails() async {
        let model = UniFiConnectionModel(profile: UniFiProfile(address: "http://192.168.1.1", key: "K"))
        await model.test()
        guard case .failed = model.status else { return XCTFail("Expected failed, got \(model.status)") }
    }
}
