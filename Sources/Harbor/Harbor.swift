import SwiftUI

@main struct Harbor: App {
    @State private var session = UniFiSession()

    var body: some Scene {
        Window("uSentry", id: "main") {
            UniFiAppView(session: session)
                .frame(minWidth: 860, minHeight: 600)
        }
        .defaultSize(width: 1100, height: 760)
        .windowToolbarStyle(.unified)
    }
}
