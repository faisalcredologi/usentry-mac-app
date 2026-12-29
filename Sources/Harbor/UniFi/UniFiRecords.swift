import Foundation

/// A loose JSON value for endpoints whose docs leave the response as `{}`.
enum JSONValue: Decodable, Equatable {
    case string(String)
    case number(Double)
    case bool(Bool)
    case null
    case array([JSONValue])
    case object([String: JSONValue])

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            self = .null
        } else if let value = try? container.decode(Bool.self) {
            self = .bool(value)
        } else if let value = try? container.decode(Double.self) {
            self = .number(value)
        } else if let value = try? container.decode(String.self) {
            self = .string(value)
        } else if let value = try? container.decode([JSONValue].self) {
            self = .array(value)
        } else {
            self = .object(try container.decode([String: JSONValue].self))
        }
    }

    var string: String? {
        switch self {
        case .string(let value): return value
        case .number(let value): return value == value.rounded() ? String(Int(value)) : String(value)
        case .bool(let value): return value ? "yes" : "no"
        default: return nil
        }
    }

    var bool: Bool? {
        if case .bool(let value) = self { return value }
        return nil
    }
}

/// One row of a list endpoint whose detailed schema is undocumented: id, a title, and a short summary.
struct UniFiRecord: Decodable, Identifiable, Equatable {
    let id: String
    let title: String
    let subtitle: String
    let enabled: Bool?

    init(from decoder: Decoder) throws {
        let values = try decoder.singleValueContainer().decode([String: JSONValue].self)
        let name = values["name"]?.string
        id = values["id"]?.string ?? name ?? values["macAddress"]?.string ?? UUID().uuidString
        title =
            name ?? values["description"]?.string ?? values["macAddress"]?.string ?? values["id"]?.string
            ?? "Untitled"
        enabled = values["enabled"]?.bool

        let skip: Set<String> = ["id", "name", "enabled", "metadata"]
        var parts: [String] = []
        if let description = values["description"]?.string, !description.isEmpty {
            parts.append(description)
        }
        for key in values.keys.sorted() where !skip.contains(key) && key != "description" {
            guard parts.count < 4 else { break }
            if let value = values[key]?.string {
                parts.append("\(key): \(value)")
            } else if case .object(let nested)? = values[key], let type = nested["type"]?.string {
                parts.append("\(key): \(type)")
            }
        }
        subtitle = parts.joined(separator: " · ")
    }

    /// Used by tests and previews.
    init(id: String, title: String, subtitle: String = "", enabled: Bool? = nil) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.enabled = enabled
    }
}
