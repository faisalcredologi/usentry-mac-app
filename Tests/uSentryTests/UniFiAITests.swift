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
        let (reply, action) = AIResponseParser.parse(#"{"reply": "16 devices are online.", "action": null}"#)
        XCTAssertEqual(reply, "16 devices are online.")
        XCTAssertNil(action)
    }

    func testParserCreatePolicyInFence() {
        let text = """
            ```json
            {"reply": "I can block it.", "action": {"type": "create_policy", "name": "Block Guest", "action_type": "BLOCK", "source_zone": "Internal", "destination_zone": "External", "ip_version": "IPV4_AND_IPV6", "logging": false}}
            ```
            """
        let (reply, action) = AIResponseParser.parse(text)
        XCTAssertEqual(reply, "I can block it.")
        XCTAssertEqual(
            action,
            .createPolicy(
                .init(
                    name: "Block Guest", actionType: "BLOCK", sourceZone: "Internal", destinationZone: "External",
                    ipVersion: "IPV4_AND_IPV6", logging: false)))
    }

    func testParserSetPolicyEnabled() {
        let (_, action) = AIResponseParser.parse(
            #"{"reply": "Done.", "action": {"type": "set_policy_enabled", "policy": "Block Guest", "enabled": false}}"#)
        XCTAssertEqual(action, .setPolicyEnabled(policy: "Block Guest", enabled: false))
    }

    func testParserFreeTextIsKeptAsReply() {
        let (reply, action) = AIResponseParser.parse("There are 16 devices online.")
        XCTAssertEqual(reply, "There are 16 devices online.")
        XCTAssertNil(action)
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
        XCTAssertNotNil(assistant.turns[0].action)

        await assistant.apply(assistant.turns[0].id, store: store)
        XCTAssertTrue(assistant.turns[0].applied, assistant.turns[0].error ?? "")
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
        await assistant.apply(assistant.turns[0].id, store: store)
        XCTAssertFalse(assistant.turns[0].applied)
        XCTAssertTrue((assistant.turns[0].error ?? "").contains("Unknown zone"), assistant.turns[0].error ?? "")
    }
}
