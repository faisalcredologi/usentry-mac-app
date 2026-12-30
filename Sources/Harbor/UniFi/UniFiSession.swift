import Foundation
import Observation
import SwiftUI

/// Which console is open, if any. Restores the saved profile from the Keychain on launch.
@MainActor @Observable final class UniFiSession {
    private(set) var store: UniFiStore?
    private(set) var connecting = false
    private(set) var error: String?
    /// The selected section; owned here so menu-bar shortcuts (⌘1–⌘5) can reach it.
    var tab: UniFiStore.Tab = .overview
    /// Global search (⌘K) and the New Rule sheet (⌘N), presented from the app view.
    var showSearch = false
    var showNewRule = false

    init() { restore() }

    private func restore() {
        do {
            guard let open = try UniFiProfile.read(), !open.key.isEmpty else { return }
            do {
                store = UniFiStore(client: try UniFiClient(address: open.address, key: open.key))
            } catch {
                self.error = error.localizedDescription
            }
        } catch {
            self.error = error.localizedDescription
        }
    }

    /// Tests the typed connection, saves it to the Keychain on success and opens the store.
    func connect(using model: UniFiConnectionModel) async {
        connecting = true
        error = nil
        defer { connecting = false }
        await model.test()
        // The connection form already shows a failed test inline; not duplicating it here.
        guard model.isConnected else { return }
        do {
            try model.save()
            restore()
        } catch {
            self.error = error.localizedDescription
        }
    }

    func disconnect() {
        if let host = store?.client.base.host() { UniFiTrust.forget(host: host) }
        try? UniFiProfile.forget()
        store = nil
    }

    /// Forgets the pinned certificate for a console address, e.g. after the console's certificate changed.
    func forgetCertificate(for address: String) {
        if let host = try? UniFiClient.integrationBase(address).host() { UniFiTrust.forget(host: host) }
        error = nil
    }
}

/// First screen: the connection form until a console is saved, then the read-only UniFi screens.
struct UniFiAppView: View {
    @Bindable var session: UniFiSession
    @State private var connection = UniFiConnectionModel()
    @State private var assistant = AIAssistant()

    var body: some View {
        Group {
            if let store = session.store {
                UniFiRootView(store: store, tab: $session.tab, assistant: assistant)
                    .sheet(isPresented: $session.showSearch) { UniFiSearchSheet(store: store, session: session) }
                    .sheet(isPresented: $session.showNewRule) { NewPolicySheet(store: store) }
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
                HStack(spacing: 14) {
                    AppMark(size: 58)
                    VStack(alignment: .leading, spacing: 4) {
                        Wordmark(size: 30)
                        Text("AI-Powered Network Guardian & Command for UniFi Systems")
                            .font(.ui(10.5, .semibold)).tracking(0.7).textCase(.uppercase)
                            .foregroundStyle(Color.dim).lineLimit(2)
                    }
                }
                Text("A read-only view of your UniFi Network.").smallText()
                UniFiConnectionView(model: connection, onSubmit: { Task { await session.connect(using: connection) } })
                HStack(spacing: 12) {
                    Button("Connect") { Task { await session.connect(using: connection) } }
                        .buttonStyle(Primary())
                        .disabled(connection.status == .testing || session.connecting)
                    if session.connecting { ProgressView().controlSize(.small) }
                    if let error = session.error {
                        Text(error).smallText().foregroundStyle(Color.coral)
                    }
                }
                if connection.pinnedHost != nil {
                    Button("Forget trusted certificate") {
                        session.forgetCertificate(for: connection.address)
                    }
                    .buttonStyle(Quiet())
                    .help("Use this after the console's certificate changed")
                }
            }
            .padding(28)
            .frame(maxWidth: 620, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background { Ambient(tone: Brand.teal, strength: 1.3).ignoresSafeArea() }
    }
}
