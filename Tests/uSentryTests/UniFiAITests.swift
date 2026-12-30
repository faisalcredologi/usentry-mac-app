import XCTest

@testable import uSentry

final class UniFiAITests: XCTestCase {
    func testChatURLAcceptsShapes() {
        XCTAssertEqual(
            AISettings(endpoint: "http://127.0.0.1:11434", model: "m").chatURL?.absoluteString,
            "http://127.0.0.1:11434/v1/chat/completions")
        XCTAssertEqual(
            AISettings(endpoint: "http://h:1/v1/", model: "m").chatURL?.absoluteString,
            "http://h:1/v1/chat/completions")
        XCTAssertEqual(
            AISettings(endpoint: "https://api.example.com/v1/chat/completions", model: "m").chatURL?.absoluteString,
            "https://api.example.com/v1/chat/completions")
        XCTAssertNil(AISettings(endpoint: "   ", model: "m").chatURL)
    }

    func testParserPlainAnswer() {
        let (reply, proposals) = AIResponseParser.parse(#"{"reply": "16 devices are online.", "actions": []}"#)
        XCTAssertEqual(reply, "16 devices are online.")
        XCTAssertTrue(proposals.isEmpty)
    }

    func testParserCreatePolicyInFence() {
        let text = """
            ```json
            {"reply": "I can block it.", "action": {"type": "create_policy", "name": "Block Guest", "action_type": "BLOCK", "source_zone": "Internal", "destination_zone": "External", "ip_version": "IPV4_AND_IPV6", "logging": false}}
            ```
            """
        let (reply, proposals) = AIResponseParser.parse(text)
        XCTAssertEqual(reply, "I can block it.")
        XCTAssertEqual(
            proposals.first?.kind,
            .createPolicy(
                .init(
                    name: "Block Guest", actionType: "BLOCK", sourceZone: "Internal", destinationZone: "External",
                    ipVersion: "IPV4_AND_IPV6", logging: false)))
    }

    func testParserSetPolicyEnabled() {
        let (_, proposals) = AIResponseParser.parse(
            #"{"reply": "Done.", "actions": [{"type": "set_policy_enabled", "why": "Stops the rule.", "policy": "Block Guest", "enabled": false}]}"#)
        XCTAssertEqual(proposals.first?.kind, .setPolicyEnabled(policy: "Block Guest", enabled: false))
        XCTAssertEqual(proposals.first?.why, "Stops the rule.")
    }

    func testParserBroadControlActions() {
        let text = """
            {"reply": "Three changes.", "actions": [
              {"type": "update_policy", "why": "Renames it.", "policy": "Block Guests", "new_name": "Guests out", "action_type": "ALLOW"},
              {"type": "delete_policy", "why": "Not needed.", "policy": "Old rule"},
              {"type": "restart_device", "why": "It needs a reboot.", "device": "Office AP"}
            ]}
            """
        let (_, proposals) = AIResponseParser.parse(text)
        XCTAssertEqual(proposals.count, 3)
        XCTAssertEqual(
            proposals[0].kind,
            .updatePolicy(policy: "Block Guests", name: "Guests out", actionType: "ALLOW", sourceZone: nil, destinationZone: nil))
        XCTAssertEqual(proposals[1].kind, .deletePolicy(policy: "Old rule"))
        XCTAssertEqual(proposals[2].kind, .restartDevice(device: "Office AP"))
        XCTAssertEqual(proposals[2].why, "It needs a reboot.")
    }

    func testParserUpdatePolicyNeedsAChange() {
        let (_, proposals) = AIResponseParser.parse(
            #"{"reply": "x", "actions": [{"type": "update_policy", "policy": "Block Guests"}]}"#)
        XCTAssertTrue(proposals.isEmpty)
    }

    func testParserFreeTextIsKeptAsReply() {
        let (reply, proposals) = AIResponseParser.parse("There are 16 devices online.")
        XCTAssertEqual(reply, "There are 16 devices online.")
        XCTAssertTrue(proposals.isEmpty)
    }

    func testParserMultipleActions() {
        let text = """
            {"reply": "Two changes.", "actions": [
              {"type": "set_policy_enabled", "why": "Turns it on.", "policy": "Block Guest", "enabled": true},
              {"type": "set_policy_logging", "why": "Keeps a record.", "policy": "Allow All Traffic", "logging": true}
            ]}
            """
        let (reply, proposals) = AIResponseParser.parse(text)
        XCTAssertEqual(reply, "Two changes.")
        XCTAssertEqual(proposals.count, 2)
        XCTAssertEqual(proposals[0].why, "Turns it on.")
        XCTAssertEqual(proposals[1].kind, .setPolicyLogging(policy: "Allow All Traffic", logging: true))
    }

    func testChatClientPostsOpenAIRequest() async throws {
        final class Seen: @unchecked Sendable {
            var request: URLRequest?
            var body: [String: Any]?
        }
        let seen = Seen()
        let client = try AIClient(
            settings: AISettings(endpoint: "http://127.0.0.1:11434", model: "qwen3:4b"), key: "sk-test"
        ) { request in
            seen.request = request
            if let data = request.httpBody {
                seen.body = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
            }
            let json = #"{"choices":[{"message":{"content":"{\"reply\":\"hi\",\"action\":null}"}}]}"#
            return (Data(json.utf8), HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!)
        }
        let out = try await client.chat(system: "sys", user: "hello")
        XCTAssertEqual(out, #"{"reply":"hi","action":null}"#)
        XCTAssertEqual(seen.request?.url?.absoluteString, "http://127.0.0.1:11434/v1/chat/completions")
        XCTAssertEqual(seen.request?.value(forHTTPHeaderField: "Authorization"), "Bearer sk-test")
        XCTAssertEqual(seen.body?["model"] as? String, "qwen3:4b")
        let messages = seen.body?["messages"] as? [[String: String]]
        XCTAssertEqual(messages?.first?["role"], "system")
        XCTAssertEqual(messages?.last?["content"], "hello")
    }
}

@MainActor
final class UniFiAssistantTests: XCTestCase {
    private let base = URL(string: "https://192.168.1.1/proxy/network/integration")!

    func testSendThenApplyCreatesPolicy() async throws {
        final class Log: @unchecked Sendable { var calls: [(String, String, String)] = [] }
        let log = Log()
        let table: [String: String] = [
            "v1/sites": #"{"count":1,"data":[{"id":"s1","name":"Default"}]}"#,
            "v1/sites/s1/firewall/zones": #"{"count":2,"data":[{"id":"z-int","name":"Internal","networkIds":[]},{"id":"z-ext","name":"External","networkIds":[]}]}"#,
            "v1/sites/s1/firewall/policies": #"{"count":0,"data":[]}"#,
        ]
        let storeClient = UniFiClient(base: base, key: "K") { request in
            let path = request.url!.path.replacingOccurrences(of: "/proxy/network/integration/", with: "")
            let body = request.httpBody.flatMap { String(data: $0, encoding: .utf8) } ?? ""
            log.calls.append((request.httpMethod ?? "", path, body))
            return (Data((table[path] ?? "{}").utf8), HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!)
        }
        let store = UniFiStore(client: storeClient)
        await store.load()

        let content = #"{"reply":"I can block guests.","action":{"type":"create_policy","name":"Block Guests","action_type":"BLOCK","source_zone":"Internal","destination_zone":"External"}}"#
        let payload = try JSONSerialization.data(withJSONObject: ["choices": [["message": ["content": content]]]])
        let ai = try AIClient(settings: AISettings(endpoint: "http://127.0.0.1:11434", model: "m")) { request in
            (payload, HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!)
        }
        let assistant = AIAssistant()
        await assistant.send("block the guest network", store: store, client: ai)
        XCTAssertEqual(assistant.turns.count, 1)
        XCTAssertEqual(assistant.turns[0].reply, "I can block guests.")
        XCTAssertEqual(assistant.turns[0].proposals.count, 1)

        assistant.review(assistant.turns[0].id, assistant.turns[0].proposals[0].id)
        XCTAssertEqual(assistant.turns[0].proposals[0].phase, .reviewing)
        await assistant.apply(assistant.turns[0].id, assistant.turns[0].proposals[0].id, store: store)
        XCTAssertEqual(assistant.turns[0].proposals[0].phase, .done)
        let post = try XCTUnwrap(log.calls.first { $0.0 == "POST" })
        XCTAssertEqual(post.1, "v1/sites/s1/firewall/policies")
        XCTAssertTrue(post.2.contains("z-int"), post.2)
        XCTAssertTrue(post.2.contains("z-ext"), post.2)
        XCTAssertTrue(post.2.contains("Block Guests"), post.2)
    }

    func testApplyRefusesUnknownZone() async throws {
        let storeClient = UniFiClient(base: base, key: "K") { request in
            (Data("{}".utf8), HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!)
        }
        let store = UniFiStore(client: storeClient)
        let content = #"{"reply":"ok","action":{"type":"create_policy","name":"X","action_type":"BLOCK","source_zone":"Nowhere","destination_zone":"External"}}"#
        let payload = try JSONSerialization.data(withJSONObject: ["choices": [["message": ["content": content]]]])
        let ai = try AIClient(settings: AISettings(endpoint: "http://127.0.0.1:11434", model: "m")) { request in
            (payload, HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!)
        }
        let assistant = AIAssistant()
        await assistant.send("do it", store: store, client: ai)
        await assistant.apply(assistant.turns[0].id, assistant.turns[0].proposals[0].id, store: store)
        guard case .failed(let message) = assistant.turns[0].proposals[0].phase else {
            return XCTFail("expected a failed phase, got \(assistant.turns[0].proposals[0].phase)")
        }
        XCTAssertTrue(message.contains("Unknown zone"), message)
    }
}
