import XCTest

@testable import uSentry

private let base = URL(string: "https://192.168.1.1/proxy/network/integration")!

private func page(_ items: String, count: Int? = nil, total: Int? = nil) -> String {
    "{\"offset\":0,\"limit\":200,\"count\":\(count ?? 0),\"totalCount\":\(total ?? count ?? 0),\"data\":[\(items)]}"
}

private func stub(_ table: [String: String], status: Int = 200) -> UniFiClient {
    UniFiClient(base: base, key: "K") { request in
        let path = request.url!.path.replacingOccurrences(of: "/proxy/network/integration/", with: "")
        let body = table[path] ?? "{}"
        return (Data(body.utf8), HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!)
    }
}

@MainActor
final class UniFiStoreTests: XCTestCase {
    private let fullTable: [String: String] = [
        "v1/sites": page(#"{"id":"s1","name":"Default","internalReference":"default"}"#, count: 1),
        "v1/sites/s1/wans": page(#"{"id":"w1","name":"WAN"}"#, count: 1),
        "v1/sites/s1/devices": page(
            #"{"id":"d1","name":"gateway","model":"UDMPRO","state":"ONLINE"},{"id":"d2","name":"ap","model":"U7","state":"OFFLINE"}"#,
            count: 2),
        "v1/sites/s1/clients": page(#"{"id":"c1","name":"laptop","type":"WIRED"}"#, count: 1),
        "v1/sites/s1/networks": page(#"{"id":"n1","name":"LAN","vlanId":1,"default":true}"#, count: 1),
        "v1/sites/s1/wifi/broadcasts": page(#"{"id":"b1","name":"SSID","enabled":true}"#, count: 1),
        "v1/sites/s1/firewall/policies": page(
            #"{"id":"p1","name":"Allow","index":2,"enabled":true,"action":{"type":"ALLOW"},"metadata":{"origin":"USER_DEFINED","configurable":true}},{"id":"p2","name":"Block","index":1,"enabled":false,"action":{"type":"BLOCK"},"metadata":{"origin":"SYSTEM_DEFINED","configurable":true}}"#,
            count: 2),
        "v1/sites/s1/firewall/policies/p1": #"{"id":"p1","name":"Allow","index":2,"enabled":true,"action":{"type":"ALLOW"},"metadata":{"origin":"USER_DEFINED","configurable":true}}"#,
        "v1/sites/s1/firewall/zones": page(#"{"id":"z1","name":"Internal","networkIds":["n1"]}"#, count: 1),
    ]

    func testLoadPopulatesEveryCollection() async {
        let store = UniFiStore(client: stub(fullTable))
        await store.load()
        XCTAssertNil(store.error)
        XCTAssertFalse(store.loading)
        XCTAssertEqual(store.site?.name, "Default")
        XCTAssertEqual(store.wans.count, 1)
        XCTAssertEqual(store.devices.count, 2)
        XCTAssertEqual(store.onlineDevices, 1)
        XCTAssertEqual(store.clients.count, 1)
        XCTAssertEqual(store.networks.count, 1)
        XCTAssertEqual(store.wifi.count, 1)
        XCTAssertEqual(store.policies.count, 2)
        XCTAssertEqual(store.enabledPolicies, 1)
        XCTAssertEqual(store.policiesByIndex.map(\.id), ["p2", "p1"])
        XCTAssertEqual(store.zones.count, 1)
        XCTAssertNotNil(store.refreshed)
    }

    func testErrorKeepsLastSnapshot() async {
        final class Switch: @unchecked Sendable { var fails = false }
        let toggle = Switch()
        let table = fullTable
        let client = UniFiClient(base: base, key: "K") { request in
            if toggle.fails { return (Data(), HTTPURLResponse(url: request.url!, statusCode: 500, httpVersion: nil, headerFields: nil)!) }
            let path = request.url!.path.replacingOccurrences(of: "/proxy/network/integration/", with: "")
            return (Data((table[path] ?? "{}").utf8), HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!)
        }
        let store = UniFiStore(client: client)
        await store.load()
        toggle.fails = true
        await store.load()
        XCTAssertNotNil(store.error)
        XCTAssertEqual(store.devices.count, 2)
    }

    func testNoSiteIsAnError() async {
        let store = UniFiStore(client: stub(["v1/sites": page("", count: 0)]))
        await store.load()
        XCTAssertNotNil(store.error)
        XCTAssertNil(store.site)
    }

    func testGetAllFollowsOffsets() async throws {
        final class Calls: @unchecked Sendable { var offsets: [String] = [] }
        let calls = Calls()
        let client = UniFiClient(base: base, key: "K") { request in
            let comps = URLComponents(url: request.url!, resolvingAgainstBaseURL: false)!
            let offset = comps.queryItems?.first(where: { $0.name == "offset" })?.value ?? "0"
            calls.offsets.append(offset)
            let body =
                offset == "0"
                ? "{\"offset\":0,\"limit\":200,\"count\":2,\"totalCount\":3,\"data\":[{\"id\":\"d1\",\"name\":\"a\",\"model\":\"m\"},{\"id\":\"d2\",\"name\":\"b\",\"model\":\"m\"}]}"
                : "{\"offset\":2,\"limit\":200,\"count\":1,\"totalCount\":3,\"data\":[{\"id\":\"d3\",\"name\":\"c\",\"model\":\"m\"}]}"
            return (Data(body.utf8), HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!)
        }
        let all: [UniFiDevice] = try await client.getAll("v1/sites/s1/devices")
        XCTAssertEqual(all.map(\.id), ["d1", "d2", "d3"])
        XCTAssertEqual(calls.offsets, ["0", "2"])
    }

    func testOneBadSectionKeepsTheRest() async {
        var table = fullTable
        // A wrong type makes the clients page fail to decode; the other sections must still load.
        table["v1/sites/s1/clients"] = #"{"data":[{"id":"c1","name":"broken","ipAddress":12}]}"#
        let store = UniFiStore(client: stub(table))
        await store.load()
        XCTAssertEqual(store.site?.name, "Default")
        XCTAssertEqual(store.devices.count, 2)
        XCTAssertEqual(store.networks.count, 1)
        XCTAssertTrue(store.clients.isEmpty)
        let message = store.error ?? ""
        XCTAssertTrue(message.contains("Clients"), message)
    }

    func testSetPolicyEnabledPutsFullObjectForUserDefined() async {
        final class Log: @unchecked Sendable { var calls: [(String, String, String)] = [] }
        let log = Log()
        let table = fullTable
        let client = UniFiClient(base: base, key: "K") { request in
            let path = request.url!.path.replacingOccurrences(of: "/proxy/network/integration/", with: "")
            let body = request.httpBody.flatMap { String(data: $0, encoding: .utf8) } ?? ""
            log.calls.append((request.httpMethod ?? "", path, body))
            return (Data((table[path] ?? "{}").utf8), HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!)
        }
        let store = UniFiStore(client: client)
        await store.load()
        log.calls.removeAll()
        let policy = try! XCTUnwrap(store.policies.first { $0.id == "p1" })
        let ok = await store.setPolicyEnabled(policy, enabled: false)
        XCTAssertTrue(ok, store.writeError ?? "")
        let put = try! XCTUnwrap(log.calls.first { $0.0 == "PUT" })
        XCTAssertEqual(put.1, "v1/sites/s1/firewall/policies/p1")
        XCTAssertTrue(put.2.contains("\"enabled\":false"), put.2)
        XCTAssertFalse(put.2.contains("\"id\":"), put.2)
        XCTAssertFalse(put.2.contains("metadata"), put.2)
        XCTAssertTrue(log.calls.contains { $0.0 == "GET" && $0.1 == "v1/sites" })
    }

    func testSetPolicyEnabledRefusesManagedPolicy() async {
        final class Log: @unchecked Sendable { var count = 0 }
        let log = Log()
        let table = fullTable
        let client = UniFiClient(base: base, key: "K") { request in
            log.count += 1
            let path = request.url!.path.replacingOccurrences(of: "/proxy/network/integration/", with: "")
            return (Data((table[path] ?? "{}").utf8), HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!)
        }
        let store = UniFiStore(client: client)
        await store.load()
        log.count = 0
        let policy = try! XCTUnwrap(store.policies.first { $0.id == "p2" })
        let ok = await store.setPolicyEnabled(policy, enabled: true)
        XCTAssertFalse(ok)
        XCTAssertTrue((store.writeError ?? "").contains("managed by UniFi"), store.writeError ?? "")
        XCTAssertEqual(log.count, 0, "no request should be sent for a managed policy")
    }

    func testSetPolicyLoggingPatches() async {
        final class Log: @unchecked Sendable { var calls: [(String, String, String)] = [] }
        let log = Log()
        let table = fullTable
        let client = UniFiClient(base: base, key: "K") { request in
            let path = request.url!.path.replacingOccurrences(of: "/proxy/network/integration/", with: "")
            let body = request.httpBody.flatMap { String(data: $0, encoding: .utf8) } ?? ""
            log.calls.append((request.httpMethod ?? "", path, body))
            return (Data((table[path] ?? "{}").utf8), HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!)
        }
        let store = UniFiStore(client: client)
        await store.load()
        log.calls.removeAll()
        let policy = try! XCTUnwrap(store.policies.first { $0.id == "p1" })
        let ok = await store.setPolicyLogging(policy, enabled: true)
        XCTAssertTrue(ok, store.writeError ?? "")
        XCTAssertEqual(log.calls.first?.0, "PATCH")
        XCTAssertEqual(log.calls.first?.1, "v1/sites/s1/firewall/policies/p1")
        XCTAssertTrue(log.calls.first?.2.contains("loggingEnabled") ?? false)
    }
}
