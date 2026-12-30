import SwiftUI

@main struct Harbor: App {
    @State private var session = UniFiSession()

    init() { Brand.registerFonts() }

    var body: some Scene {
        Window("uSentry", id: "main") {
            UniFiAppView(session: session)
                .frame(minWidth: 860, minHeight: 600)
        }
        .defaultSize(width: 1100, height: 760)
        .windowToolbarStyle(.unified)
        .commands {
            CommandMenu("Network") {
                Button("Search…") { session.showSearch = true }
                    .keyboardShortcut("k", modifiers: .command)
                    .disabled(session.store == nil)
                Button("Ask AI") { session.tab = .assistant }
                    .keyboardShortcut("j", modifiers: .command)
                    .disabled(session.store == nil)
                Button("New Rule…") { session.showNewRule = true }
                    .keyboardShortcut("n", modifiers: .command)
                    .disabled(session.store == nil)
            }
            CommandMenu("Section") {
                ForEach(Array(UniFiStore.Tab.allCases.enumerated()), id: \.element) { index, tab in
                    if index < 10 {
                        Button(tab.rawValue) { session.tab = tab }
                            .keyboardShortcut(
                                KeyEquivalent(Character(index == 9 ? "0" : String(index + 1))), modifiers: .command
                            )
                            .disabled(session.store == nil)
                    } else {
                        Button(tab.rawValue) { session.tab = tab }
                            .disabled(session.store == nil)
                    }
                }
            }
        }
    }
}
