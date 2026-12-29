import Foundation
import Security

/// One saved UniFi console: address + API key. Stored in the Keychain, never synced.
struct UniFiProfile: Codable, Equatable, Identifiable {
    var address = "https://192.168.1.1"
    var key = ""
    var name: String?

    /// Same id for the same console, however the address is typed.
    var id: String {
        let base = try? UniFiClient.integrationBase(address)
        let host = base?.host()?.lowercased() ?? address.lowercased()
        if let port = base?.port, port != 443 { return "\(host):\(port)" }
        return host
    }
    var title: String { [name, id].compactMap { $0 }.first { !$0.isEmpty } ?? id }
    var login: [String] { [address, key] }

    static let query: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: "local.usentry.unifi",
        kSecAttrAccount as String: "console",
    ]

    /// The console that is open.
    static func read() throws -> UniFiProfile? { try all().first }

    /// Every saved console, the open one first.
    static func all() throws -> [UniFiProfile] {
        var q = query
        q[kSecReturnData as String] = true
        var value: CFTypeRef?
        let result = SecItemCopyMatching(q as CFDictionary, &value)
        if result == errSecItemNotFound { return [] }
        guard result == errSecSuccess, let data = value as? Data else {
            throw UniFiError(message: "Unable to read Keychain. Unlock it and reopen uSentry.")
        }
        return try JSONDecoder().decode(Stored.self, from: data).list
    }

    /// One Keychain item holds all consoles.
    struct Stored: Codable {
        var list: [UniFiProfile]
        private enum Keys: String, CodingKey { case others }
        init(_ list: [UniFiProfile]) { self.list = list }
        init(from decoder: Decoder) throws {
            let open = try UniFiProfile(from: decoder)
            list = [open] + (try decoder.container(keyedBy: Keys.self).decodeIfPresent([UniFiProfile].self, forKey: .others) ?? [])
        }
        func encode(to encoder: Encoder) throws {
            try list.first?.encode(to: encoder)
            var more = encoder.container(keyedBy: Keys.self)
            try more.encode(Array(list.dropFirst()), forKey: .others)
        }
    }

    static func keep(_ list: [UniFiProfile]) throws {
        guard !list.isEmpty else { return try forget() }
        let changes: [String: Any] = [
            kSecValueData as String: try JSONEncoder().encode(Stored(list)),
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
        ]
        var result = SecItemUpdate(Self.query as CFDictionary, changes as CFDictionary)
        if result == errSecItemNotFound {
            var q = Self.query.merging(changes) { _, new in new }
            result = SecItemAdd(q as CFDictionary, nil)
        }
        guard result == errSecSuccess else {
            throw UniFiError(message: "Keychain could not save this connection.")
        }
    }

    /// Forgets every saved console.
    static func forget() throws {
        let result = SecItemDelete(query as CFDictionary)
        guard [errSecSuccess, errSecItemNotFound].contains(result) else {
            throw UniFiError(message: "Keychain could not remove this connection.")
        }
    }
}
