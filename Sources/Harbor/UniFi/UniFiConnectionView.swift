import SwiftUI

/// UniFi console connection screen: address + API key + "Test connection".
struct UniFiConnectionView: View {
    var model: UniFiConnectionModel

    private var addressText: Binding<String> {
        Binding(get: { model.address }, set: { model.address = $0 })
    }
    private var keyText: Binding<String> {
        Binding(get: { model.key }, set: { model.key = $0 })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("UniFi console").titleFont(15)
            Text("Create an API key on the console: UniFi Network → Settings → Integrations → API Keys.")
                .smallText()
            Grid(alignment: .leading, verticalSpacing: 11) {
                GridRow {
                    Text("Address").fontWeight(.medium)
                    TextField("https://192.168.1.1", text: addressText).inputStyle()
                }
                GridRow {
                    Text("API key").fontWeight(.medium)
                    SecureField("X-API-Key", text: keyText).inputStyle()
                }
            }
            HStack(spacing: 12) {
                Button("Test connection") { Task { await model.test() } }
                    .buttonStyle(Primary())
                    .disabled(model.address.isEmpty || model.key.isEmpty || model.status == .testing)
                status
            }
        }
        .panel()
    }

    @ViewBuilder private var status: some View {
        switch model.status {
        case .idle:
            EmptyView()
        case .testing:
            ProgressView().controlSize(.small)
        case .connected(let site):
            Label("Connected — " + site, systemImage: "checkmark.circle").smallText()
        case .failed(let message):
            Text(message).smallText().foregroundStyle(Color.coral)
        }
    }
}
