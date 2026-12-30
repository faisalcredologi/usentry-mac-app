import XCTest

@testable import uSentry

final class UniFiW4Tests: XCTestCase {
    private let base = URL(string: "https://192.168.1.1/proxy/network/integration")!

    func testTrafficParser() {
        let root: [String: Any] = [
            "total_usage_by_app": [
                ["application": 185, "bytes_received": 100.0, "bytes_transmitted": 50.0, "client_count": 3, "total_bytes": 150.0]
            ],
            "client_usage_by_app": [
                ["client": ["mac": "aa:bb", "name": "Laptop"], "usage_by_app": [["bytes_received": 10.0, "bytes_transmitted": 5.0]]]
            ],
        ]
        let summary = UniFiTrafficParser.summary(root, apps: [185: "YouTube"])
        XCTAssertEqual(summary.downloadBytes, 100)
        XCTAssertEqual(summary.uploadBytes, 50)
        XCTAssertEqual(summary.topApps.first?.name, "YouTube")
        XCTAssertEqual(summary.topApps.first?.clients, 3)
        XCTAssertEqual(summary.topClients.first?.name, "Laptop")
        let health = UniFiTrafficParser.health([
            "data": [["subsystem": "wan", "rx_bytes-r": 1000.0, "tx_bytes-r": 500.0], ["subsystem": "www", "latency": 4.0, "uptime": 9.0]]
        ])
        XCTAssertEqual(health?.downloadBps, 1000)
        XCTAssertEqual(health?.latencyMs, 4)
        let speeds = UniFiTrafficParser.speedtests([
            "data": [["id": "a", "download_mbps": 624.0, "upload_mbps": 906.0, "latency_ms": 5.0, "time": 1790849015331.0, "wan_networkgroup": "WAN"]]
        ])
        XCTAssertEqual(speeds.first?.downloadMbps, 624)
        XCTAssertEqual(speeds.first?.network, "WAN")
    }

    func testRecordDecodesLooseObject() throws {
        let json =
            #"{"id":"r1","name":"Allow printers","enabled":true,"action":"ALLOW","description":"Office","metadata":{"origin":"USER_DEFINED"}}"#
        let record = try JSONDecoder().decode(UniFiRecord.self, from: Data(json.utf8))
        XCTAssertEqual(record.id, "r1")
        XCTAssertEqual(record.title, "Allow printers")
        XCTAssertEqual(record.enabled, true)
        XCTAssertTrue(record.subtitle.contains("Office"), record.subtitle)
        XCTAssertTrue(record.subtitle.contains("action: ALLOW"), record.subtitle)
    }

    func testRecordFallsBackToMacThenId() throws {
        let pending = try JSONDecoder().decode(
            UniFiRecord.self, from: Data(#"{"macAddress":"aa:bb:cc:dd:ee:ff","model":"U6+"}"#.utf8))
        XCTAssertEqual(pending.id, "aa:bb:cc:dd:ee:ff")
        XCTAssertEqual(pending.title, "aa:bb:cc:dd:ee:ff")

        let anonymous = try JSONDecoder().decode(UniFiRecord.self, from: Data(#"{"id":"x9","type":"PORTS"}"#.utf8))
        XCTAssertEqual(anonymous.title, "x9")
        XCTAssertTrue(anonymous.subtitle.contains("type: PORTS"), anonymous.subtitle)
    }

    @MainActor private func store(_ table: [String: String], log: ((String, String, String) -> Void)? = nil) -> UniFiStore {
        UniFiStore(
            client: UniFiClient(base: base, key: "K") { request in
                let path = request.url!.path.replacingOccurrences(of: "/proxy/network/integration/", with: "")
                let body = request.httpBody.flatMap { String(data: $0, encoding: .utf8) } ?? ""
                log?(request.httpMethod ?? "", path, body)
                return (
                    Data((table[path] ?? "{}").utf8),
                    HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
                )
            })
    }

    @MainActor
    func testStoreLoadsRecords() async {
        let table: [String: String] = [
            "v1/sites": #"{"count":1,"data":[{"id":"s1","name":"Default"}]}"#,
            "v1/sites/s1/acl-rules": #"{"count":1,"data":[{"id":"r1","name":"Allow printers","enabled":true}]}"#,
            "v1/sites/s1/dns/policies": #"{"count":1,"data":[{"id":"d1","name":"pi.local","type":"A_RECORD","enabled":true}]}"#,
            "v1/pending-devices": #"{"count":1,"data":[{"macAddress":"aa:bb:cc:dd:ee:ff","model":"U6+"}]}"#,
            "v1/sites/s1/device-tags": #"{"count":1,"data":[{"name":"6G","deviceIds":["d1"]}]}"#,
        ]
        let store = store(table)
        await store.load()
        XCTAssertEqual(store.aclRules.first?.title, "Allow printers")
        XCTAssertEqual(store.dnsPolicies.first?.title, "pi.local")
        XCTAssertEqual(store.pendingDevices.first?.title, "aa:bb:cc:dd:ee:ff")
        XCTAssertEqual(store.deviceTags.first?.title, "6G")
        XCTAssertTrue(store.trafficLists.isEmpty)
    }

    @MainActor
    func testRestartDevicePostsAction() async {
        final class Log: @unchecked Sendable { var calls: [(String, String, String)] = [] }
        let log = Log()
        let table: [String: String] = [
            "v1/sites": #"{"count":1,"data":[{"id":"s1","name":"Default"}]}"#,
            "v1/sites/s1/devices": #"{"count":1,"data":[{"id":"dev1","name":"AP","model":"U6+","state":"ONLINE"}]}"#,
        ]
        let store = store(table) { log.calls.append(($0, $1, $2)) }
        await store.load()
        let device = store.devices[0]
        log.calls.removeAll()
        let ok = await store.restartDevice(device)
        XCTAssertTrue(ok, store.writeError ?? "")
        let post = try! XCTUnwrap(log.calls.first { $0.0 == "POST" })
        XCTAssertEqual(post.1, "v1/sites/s1/devices/dev1/actions")
        XCTAssertTrue(post.2.contains("RESTART"), post.2)
    }

    @MainActor
    func testCreatePolicySendsEnabledFlag() async {
        final class Log: @unchecked Sendable { var calls: [(String, String, String)] = [] }
        let log = Log()
        let table: [String: String] = [
            "v1/sites": #"{"count":1,"data":[{"id":"s1","name":"Default"}]}"#
        ]
        let store = store(table) { log.calls.append(($0, $1, $2)) }
        await store.load()
        log.calls.removeAll()
        let ok = await store.createPolicy(
            name: "Block guest", actionType: "BLOCK", sourceZoneId: "z1", destinationZoneId: "z2", enabled: false)
        XCTAssertTrue(ok, store.writeError ?? "")
        let post = try! XCTUnwrap(log.calls.first { $0.0 == "POST" })
        XCTAssertEqual(post.1, "v1/sites/s1/firewall/policies")
        XCTAssertTrue(post.2.contains("\"enabled\":false"), post.2)
    }

    @MainActor
    func testUpdatePolicyPutsEditedObject() async {
        final class Log: @unchecked Sendable { var calls: [(String, String, String)] = [] }
        let log = Log()
        let live = #"{"id":"p1","index":1,"name":"Old","enabled":true,"action":{"type":"BLOCK"},"source":{"zoneId":"z1"},"destination":{"zoneId":"z2"},"metadata":{"origin":"USER_DEFINED"}}"#
        let table: [String: String] = [
            "v1/sites": #"{"count":1,"data":[{"id":"s1","name":"Default"}]}"#,
            "v1/sites/s1/firewall/policies": #"{"count":1,"data":[\#(live)]}"#,
            "v1/sites/s1/firewall/policies/p1": live,
        ]
        let store = store(table) { log.calls.append(($0, $1, $2)) }
        await store.load()
        log.calls.removeAll()
        let policy = store.policies[0]
        let ok = await store.updatePolicy(policy, name: "New name", actionType: "ALLOW", destinationZoneId: "z9")
        XCTAssertTrue(ok, store.writeError ?? "")
        let put = try! XCTUnwrap(log.calls.first { $0.0 == "PUT" })
        XCTAssertEqual(put.1, "v1/sites/s1/firewall/policies/p1")
        XCTAssertTrue(put.2.contains("New name"), put.2)
        XCTAssertTrue(put.2.contains("ALLOW"), put.2)
        XCTAssertTrue(put.2.contains("z9"), put.2)
        XCTAssertFalse(put.2.contains("metadata"), put.2)
        XCTAssertFalse(put.2.contains("\"index\""), put.2)
    }

    @MainActor
    func testUpdatePolicyRefusesManaged() async {
        let table: [String: String] = [
            "v1/sites": #"{"count":1,"data":[{"id":"s1","name":"Default"}]}"#,
            "v1/sites/s1/firewall/policies": #"{"count":1,"data":[{"id":"p2","index":2,"name":"System","enabled":true,"action":{"type":"BLOCK"},"metadata":{"origin":"SYSTEM_DEFINED"}}]}"#,
        ]
        let store = store(table)
        await store.load()
        let ok = await store.updatePolicy(store.policies[0], name: "Nope")
        XCTAssertFalse(ok)
        XCTAssertTrue((store.writeError ?? "").contains("managed by UniFi"), store.writeError ?? "")
    }

    @MainActor
    func testAdoptDevicePostsMac() async {
        final class Log: @unchecked Sendable { var calls: [(String, String, String)] = [] }
        let log = Log()
        let table: [String: String] = [
            "v1/sites": #"{"count":1,"data":[{"id":"s1","name":"Default"}]}"#
        ]
        let store = store(table) { log.calls.append(($0, $1, $2)) }
        await store.load()
        log.calls.removeAll()
        let ok = await store.adoptDevice(macAddress: "aa:bb:cc:dd:ee:ff")
        XCTAssertTrue(ok, store.writeError ?? "")
        let post = try! XCTUnwrap(log.calls.first { $0.0 == "POST" })
        XCTAssertEqual(post.1, "v1/sites/s1/devices")
        XCTAssertTrue(post.2.contains("aa:bb:cc:dd:ee:ff"), post.2)
    }
}
