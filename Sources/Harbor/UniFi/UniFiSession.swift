import Foundation
import Observation
import SwiftUI

/// Which console is open, if any. Restores the saved profile from the Keychain on launch.
@MainActor @Observable final class UniFiSession {
    private(set) var store: UniFiStore?
    private(set) var connecting = false
    private(set) var error: String?

    init() { restore() }

    private func restore() {
        guard let profile = try? UniFiProfile.read(), !profile.key.isEmpty,
            let client = try? UniFiClient(address: profile.address, key: profile.key)
        else { return }
        store = UniFiStore(client: client)
    }

    /// Tests the typed connection, saves it to the Keychain on success and opens the store.
    func connect(using model: UniFiConnectionModel) async {
        connecting = true
        error = nil
        defer { connecting = false }
        await model.test()
        guard model.isConnected else {
            if case .failed(let message) = model.status { error = message }
            return
        }
        do {
            try model.save()
            restore()
        } catch {
            self.error = error.localizedDescription
        }
    }

    func disconnect() {
        try? UniFiProfile.forget()
        store = nil
    }
}

/// First screen: the connection form until a console is saved, then the read-only UniFi screens.
struct UniFiAppView: View {
    var session: UniFiSession
    @State private var connection = UniFiConnectionModel()

    var body: some View {
        Group {
            if let store = session.store {
                UniFiRootView(store: store)
                    .toolbar {
                        ToolbarItem {
                            Button("Disconnect") { session.disconnect() }
                                .help("Forget the saved console")
                        }
                    }
            } else {
                connectScreen
            }
        }
    }

    private var connectScreen: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("uSentry").titleFont(28)
                Text("A read-only view of your UniFi Network.").smallText()
                UniFiConnectionView(model: connection)
                HStack(spacing: 12) {
                    Button("Connect") { Task { await session.connect(using: connection) } }
                        .buttonStyle(Primary())
                        .disabled(connection.status == .testing || session.connecting)
                    if session.connecting { ProgressView().controlSize(.small) }
                    if let error = session.error {
                        Text(error).smallText().foregroundStyle(Color.coral)
                    }
                }
            }
            .padding(28)
            .frame(maxWidth: 620, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
