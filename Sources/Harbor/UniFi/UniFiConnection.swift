import Foundation
import Observation

/// Connection screen state: console address + API key, and a "Test connection" probe.
@MainActor @Observable final class UniFiConnectionModel {
    enum Status: Equatable {
        case idle
        case testing
        case connected(site: String)
        case failed(String)
    }

    var address: String
    var key: String
    private(set) var status: Status = .idle

    private let makeClient: (String, String) throws -> UniFiClient

    init(
        profile: UniFiProfile = UniFiProfile(),
        makeClient: @escaping (String, String) throws -> UniFiClient = { try UniFiClient(address: $0, key: $1) }
    ) {
        self.address = profile.address
        self.key = profile.key
        self.makeClient = makeClient
    }

    var profile: UniFiProfile { UniFiProfile(address: address, key: key) }

    /// The host of the typed address, when a certificate is pinned for it.
    var pinnedHost: String? {
        guard let host = try? UniFiClient.integrationBase(address).host(),
            UniFiTrust.stored(host: host) != nil
        else { return nil }
        return host
    }

    var isConnected: Bool {
        if case .connected = status { return true }
        return false
    }

    /// Calls `v1/sites` with the typed address and key; shows the site name or the error.
    func test() async {
        status = .testing
        do {
            let client = try makeClient(address, key)
            let data = try await client.get("v1/sites")
            let page = try JSONDecoder().decode(UniFiPage<UniFiSite>.self, from: data)
            guard let site = page.data.first else {
                throw UniFiError(message: "No UniFi sites found on this console.")
            }
            status = .connected(site: site.name)
        } catch {
            status = .failed(error.localizedDescription)
        }
    }

    /// Saves the typed console to the Keychain.
    func save() throws {
        try UniFiProfile.keep([profile])
    }
}
