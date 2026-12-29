import SwiftUI

/// Root of the uSentry UI: a picker over the five UniFi screens.
struct UniFiRootView: View {
    @State private var store: UniFiStore
    @Binding var tab: UniFiStore.Tab
    var assistant: AIAssistant

    init(store: UniFiStore, tab: Binding<UniFiStore.Tab>, assistant: AIAssistant) {
        _store = State(initialValue: store)
        _tab = tab
        self.assistant = assistant
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                AppMark(size: 26)
                Wordmark(size: 16)
                Picker("Section", selection: $tab) {
                    ForEach(UniFiStore.Tab.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                Button("Reload", systemImage: "arrow.clockwise") { Task { await store.load() } }
                    .labelStyle(.iconOnly)
                    .buttonStyle(Quiet())
                    .disabled(store.loading)
                    .keyboardShortcut("r", modifiers: .command)
                    .help("Reload from the console")
                if store.loading { ProgressView().controlSize(.small) }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 12)

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if let writeError = store.writeError {
                        Label(writeError, systemImage: "exclamationmark.triangle.fill")
                            .font(.ui(12)).foregroundStyle(Color.coral)
                    }
                    if let error = store.error {
                        Label(error, systemImage: "exclamationmark.triangle.fill")
                            .font(.ui(12)).foregroundStyle(Color.amber)
                    }
                    if store.site == nil && store.loading {
                        ProgressView().padding(.top, 40)
                    } else if store.site == nil, let error = store.error {
                        EmptyCard(
                            image: "wifi.exclamationmark",
                            title: "Could not load data",
                            hint: error)
                    } else if store.site == nil {
                        EmptyCard(
                            image: "network",
                            title: "No data yet",
                            hint: "Reload to fetch data from the console.")
                    } else {
                        content
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 40)
                .frame(maxWidth: 1200, alignment: .leading)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .task { if store.site == nil { await store.load() } }
    }

    @ViewBuilder private var content: some View {
        switch tab {
        case .overview: UniFiOverviewScreen(store: store)
        case .devices: UniFiDevicesScreen(store: store)
        case .clients: UniFiClientsScreen(store: store)
        case .networks: UniFiNetworksScreen(store: store)
        case .firewall: UniFiFirewallScreen(store: store)
        case .assistant: UniFiAssistantScreen(store: store, assistant: assistant)
        }
    }
}

// MARK: - Overview

struct UniFiOverviewScreen: View {
    var store: UniFiStore

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 210), spacing: 12)], spacing: 12) {
            UniFiCard(title: "Site") { Text(store.site?.name ?? "—").titleFont(20) }
            UniFiCard(title: "WAN") {
                Text(store.wans.map(\.name).joined(separator: ", ")).titleFont(15)
            }
            UniFiCard(title: "Devices") {
                Text("\(store.onlineDevices) online / \(store.devices.count)").titleFont(20)
            }
            UniFiCard(title: "Clients") { Text("\(store.clients.count)").titleFont(20) }
            UniFiCard(title: "Networks") { Text("\(store.networks.count)").titleFont(20) }
            UniFiCard(title: "Wi-Fi") { Text("\(store.wifi.count)").titleFont(20) }
            UniFiCard(title: "Firewall policies") {
                Text("\(store.enabledPolicies) enabled / \(store.policies.count)").titleFont(20)
            }
            UniFiCard(title: "Firewall zones") { Text("\(store.zones.count)").titleFont(20) }
        }
    }
}

// MARK: - Devices

struct UniFiDevicesScreen: View {
    var store: UniFiStore
    @State private var query = ""
    @State private var selected: UniFiDevice?

    private var filtered: [UniFiDevice] {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard !q.isEmpty else { return store.devices }
        return store.devices.filter { device in
            [device.name, device.model, device.ipAddress ?? "", device.macAddress ?? ""]
                .contains { $0.lowercased().contains(q) }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            UniFiFilterField(text: $query, placeholder: "Filter devices by name, model, IP or MAC")
            ForEach(filtered) { device in
                Button { selected = device } label: {
                    UniFiRow(
                        title: device.name,
                        subtitle: [device.model, device.ipAddress, device.firmwareVersion].compactMap { $0 }
                            .joined(separator: " · "),
                        badge: device.state,
                        badgeTint: device.state == "ONLINE" ? .lime : .dim)
                }
                .buttonStyle(.plain)
            }
            if filtered.isEmpty { Text("No devices match the filter.").smallText() }
        }
        .sheet(item: $selected) { device in DeviceDetailSheet(store: store, device: device) }
    }
}

/// The sheet for one device: detail plus the latest statistics.
struct DeviceDetailSheet: View {
    var store: UniFiStore
    let device: UniFiDevice
    @State private var detail: UniFiDeviceDetail?
    @State private var stats: UniFiDeviceStatistics?
    @State private var error: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(device.name).titleFont(20)
                if let error {
                    Text(error).font(.ui(12)).foregroundStyle(Color.coral)
                }
                if let detail {
                    VStack(alignment: .leading, spacing: 8) {
                        UniFiDetailRow(label: "Model", value: detail.model ?? "—")
                        UniFiDetailRow(label: "State", value: detail.state ?? "—")
                        UniFiDetailRow(label: "IP address", value: detail.ipAddress ?? "—")
                        UniFiDetailRow(label: "MAC address", value: detail.macAddress ?? "—")
                        UniFiDetailRow(label: "Firmware", value: detail.firmwareVersion ?? "—")
                        UniFiDetailRow(
                            label: "Update available", value: detail.firmwareUpdatable == true ? "Yes" : "No")
                        UniFiDetailRow(label: "Adopted", value: UniFiFormat.date(detail.adoptedAt))
                        UniFiDetailRow(label: "Provisioned", value: UniFiFormat.date(detail.provisionedAt))
                    }
                } else if error == nil {
                    ProgressView().controlSize(.small)
                }
                if let stats {
                    Text("Statistics").titleFont(15).padding(.top, 6)
                    VStack(alignment: .leading, spacing: 8) {
                        UniFiDetailRow(label: "Uptime", value: UniFiFormat.duration(stats.uptimeSec))
                        UniFiDetailRow(label: "CPU", value: UniFiFormat.percent(stats.cpuUtilizationPct))
                        UniFiDetailRow(label: "Memory", value: UniFiFormat.percent(stats.memoryUtilizationPct))
                        UniFiDetailRow(label: "Load (1 / 5 / 15 min)", value: UniFiFormat.load(stats))
                        UniFiDetailRow(label: "Uplink TX", value: UniFiFormat.rate(stats.uplink?.txRateBps))
                        UniFiDetailRow(label: "Uplink RX", value: UniFiFormat.rate(stats.uplink?.rxRateBps))
                        UniFiDetailRow(label: "Last heartbeat", value: UniFiFormat.date(stats.lastHeartbeatAt))
                    }
                }
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(width: 520, height: 520)
        .task { await load() }
    }

    private func load() async {
        do {
            let (found, statistics) = try await store.deviceDetail(device)
            detail = found
            stats = statistics
        } catch {
            self.error = error.localizedDescription
        }
    }
}

// MARK: - Clients

struct UniFiClientsScreen: View {
    var store: UniFiStore
    @State private var query = ""
    @State private var selected: UniFiClientInfo?

    private var filtered: [UniFiClientInfo] {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard !q.isEmpty else { return store.clients }
        return store.clients.filter { client in
            [client.name ?? "", client.type ?? "", client.ipAddress ?? "", client.macAddress ?? ""]
                .contains { $0.lowercased().contains(q) }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            UniFiFilterField(text: $query, placeholder: "Filter clients by name, type, IP or MAC")
            ForEach(filtered) { client in
                Button { selected = client } label: {
                    UniFiRow(
                        title: client.name ?? client.macAddress ?? client.id,
                        subtitle: [client.type, client.ipAddress, client.macAddress].compactMap { $0 }
                            .joined(separator: " · "))
                }
                .buttonStyle(.plain)
            }
            if filtered.isEmpty { Text("No clients match the filter.").smallText() }
        }
        .sheet(item: $selected) { client in ClientDetailSheet(store: store, client: client) }
    }
}

/// The sheet for one client.
struct ClientDetailSheet: View {
    var store: UniFiStore
    let client: UniFiClientInfo
    @State private var detail: UniFiClientInfo?

    private var shown: UniFiClientInfo { detail ?? client }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(shown.name ?? shown.macAddress ?? "Client").titleFont(20)
                VStack(alignment: .leading, spacing: 8) {
                    UniFiDetailRow(label: "Type", value: shown.type ?? "—")
                    UniFiDetailRow(label: "IP address", value: shown.ipAddress ?? "—")
                    UniFiDetailRow(label: "MAC address", value: shown.macAddress ?? "—")
                    UniFiDetailRow(label: "Connected at", value: UniFiFormat.date(shown.connectedAt))
                    UniFiDetailRow(label: "Uplink device", value: shown.uplinkDeviceId ?? "—")
                    UniFiDetailRow(label: "Client ID", value: shown.clientID ?? "— (Teleport peer)")
                }
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(width: 480, height: 340)
        .task {
            if let found = try? await store.clientDetail(client) { detail = found }
        }
    }
}

// MARK: - Networks & Wi-Fi

struct UniFiNetworksScreen: View {
    var store: UniFiStore

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Networks").titleFont(15)
            ForEach(store.networks) { network in
                UniFiRow(
                    title: network.name,
                    subtitle: [
                        "VLAN \(network.vlanId.map(String.init) ?? "—")", network.management,
                        network.isDefault == true ? "default" : nil,
                    ]
                    .compactMap { $0 }.joined(separator: " · "),
                    badge: network.enabled == false ? "disabled" : nil)
            }
            Text("Wi-Fi").titleFont(15).padding(.top, 8)
            ForEach(store.wifi) { broadcast in
                UniFiRow(
                    title: broadcast.name,
                    subtitle: [
                        broadcast.type, broadcast.securityConfiguration?.type,
                        broadcast.broadcastingFrequenciesGHz.map { $0.map { "\($0) GHz" }.joined(separator: ", ") },
                    ]
                    .compactMap { $0 }.joined(separator: " · "),
                    badge: broadcast.enabled == false ? "disabled" : nil)
            }
        }
    }
}

// MARK: - Firewall

struct UniFiFirewallScreen: View {
    var store: UniFiStore
    @State private var selected: UniFiFirewallPolicy?

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Policies").titleFont(15)
            ForEach(store.policiesByIndex) { policy in
                Button { selected = policy } label: {
                    UniFiRow(
                        title: policy.name,
                        subtitle: ["Rule \(policy.index)", policy.action.type ?? "—", policy.isUserDefined ? nil : "managed"]
                            .compactMap { $0 }.joined(separator: " · "),
                        badge: policy.enabled ? "enabled" : "disabled",
                        badgeTint: policy.enabled ? .lime : .dim)
                }
                .buttonStyle(.plain)
            }
            Text("Zones").titleFont(15).padding(.top, 8)
            ForEach(store.zones) { zone in
                UniFiRow(
                    title: zone.name,
                    subtitle: zone.networkIds.count == 1 ? "1 network" : "\(zone.networkIds.count) networks")
            }
        }
        .sheet(item: $selected) { policy in PolicyDetailSheet(store: store, policy: policy) }
    }
}

/// One firewall policy: its fields plus the two writes the API allows (enabled for user-defined
/// policies, logging via PATCH for configurable ones).
struct PolicyDetailSheet: View {
    var store: UniFiStore
    let policy: UniFiFirewallPolicy
    @State private var pendingEnable: Bool?

    private var live: UniFiFirewallPolicy { store.policies.first { $0.id == policy.id } ?? policy }

    private func zoneName(_ id: String?) -> String {
        guard let id else { return "—" }
        return store.zones.first { $0.id == id }?.name ?? id
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(live.name).titleFont(20)
                VStack(alignment: .leading, spacing: 8) {
                    UniFiDetailRow(label: "Index", value: "\(live.index)")
                    UniFiDetailRow(label: "Action", value: live.action.type ?? "—")
                    UniFiDetailRow(label: "Source zone", value: zoneName(live.source?.zoneId))
                    UniFiDetailRow(label: "Destination zone", value: zoneName(live.destination?.zoneId))
                    UniFiDetailRow(label: "Origin", value: live.metadata?.origin ?? "—")
                }
                Divider()
                Toggle(
                    "Enabled",
                    isOn: Binding(
                        get: { live.enabled },
                        set: { on in
                            if live.isUserDefined {
                                pendingEnable = on
                            } else {
                                Task { await store.setPolicyEnabled(live, enabled: on) }
                            }
                        })
                )
                .toggleStyle(.switch)
                .disabled(!live.isUserDefined || store.writing)
                if !live.isUserDefined {
                    Text("Managed by UniFi — the API does not allow changing system-defined or derived policies.")
                        .smallText()
                }
                Toggle(
                    "Logging",
                    isOn: Binding(
                        get: { live.loggingEnabled ?? false },
                        set: { on in Task { await store.setPolicyLogging(live, enabled: on) } })
                )
                .toggleStyle(.switch)
                .disabled(!live.isConfigurable || store.writing)
                if store.writing { ProgressView().controlSize(.small) }
                if let writeError = store.writeError {
                    Text(writeError).font(.ui(12)).foregroundStyle(Color.coral)
                }
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(width: 520, height: 460)
        .confirmationDialog(
            pendingEnable == true ? "Enable this policy?" : "Disable this policy?",
            isPresented: Binding(get: { pendingEnable != nil }, set: { if !$0 { pendingEnable = nil } }),
            titleVisibility: .visible
        ) {
            if let enable = pendingEnable {
                Button(enable ? "Enable" : "Disable") {
                    Task { await store.setPolicyEnabled(live, enabled: enable) }
                }
            }
            Button("Cancel", role: .cancel) { pendingEnable = nil }
        } message: {
            Text(pendingEnable == true ? "It takes effect immediately." : "It stops being enforced immediately.")
        }
    }
}

// MARK: - Assistant

struct UniFiAssistantScreen: View {
    var store: UniFiStore
    var assistant: AIAssistant
    @State private var draft = ""
    @State private var showSettings = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Text("Assistant").titleFont(15)
                Text(AISettings.load().model).smallText()
                Spacer()
                Button("Model settings…") { showSettings = true }.buttonStyle(Quiet())
            }
            HStack(spacing: 8) {
                TextField("Ask about your network, or describe a change…", text: $draft)
                    .inputStyle()
                    .onSubmit { send() }
                Button("Send") { send() }
                    .buttonStyle(Primary())
                    .disabled(draft.trimmingCharacters(in: .whitespaces).isEmpty || assistant.sending)
            }
            if assistant.sending {
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small)
                    Text("Thinking…").smallText()
                }
            }
            if assistant.turns.isEmpty {
                Text(
                    "Ask a question, or describe a change. uSentry asks the model for a proposal; nothing is sent to the console until you press Apply."
                )
                .smallText()
            }
            ForEach(assistant.turns) { turn in
                UniFiAssistantTurn(turn: turn, store: store, assistant: assistant)
            }
        }
        .sheet(isPresented: $showSettings) { AISettingsSheet() }
    }

    private func send() {
        let text = draft
        draft = ""
        Task { await assistant.send(text, store: store) }
    }
}

struct UniFiAssistantTurn: View {
    let turn: AIAssistant.Turn
    var store: UniFiStore
    var assistant: AIAssistant

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(turn.prompt).titleFont(13)
            if !turn.reply.isEmpty { Text(turn.reply).font(.ui(13)).foregroundStyle(Color.ink) }
            if let error = turn.error { Text(error).font(.ui(12)).foregroundStyle(Color.coral) }
            if let action = turn.action, !turn.applied, !turn.dismissed {
                proposal(action)
            }
            if turn.applied { Text("Applied").font(.ui(12)).foregroundStyle(Color.lime) }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .panel(10, radius: 14)
    }

    @ViewBuilder private func proposal(_ action: AIAction) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title(action)).titleFont(13)
            Text(detail(action)).smallText()
            HStack(spacing: 8) {
                Button("Apply") { Task { await assistant.apply(turn.id, store: store) } }
                    .buttonStyle(Primary())
                    .disabled(store.writing)
                Button("Dismiss") { assistant.dismiss(turn.id) }.buttonStyle(Quiet())
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Brand.slate.opacity(0.5)))
    }

    private func title(_ action: AIAction) -> String {
        switch action {
        case .createPolicy(let p):
            return "Create firewall policy “\(p.name)”"
        case .setPolicyEnabled(let name, let enabled):
            return (enabled ? "Enable policy “" : "Disable policy “") + name + "”"
        case .setPolicyLogging(let name, let logging):
            return (logging ? "Turn on logging for “" : "Turn off logging for “") + name + "”"
        }
    }

    private func detail(_ action: AIAction) -> String {
        switch action {
        case .createPolicy(let p):
            return "\(p.actionType) · \(p.sourceZone) → \(p.destinationZone) · \(p.ipVersion)"
        case .setPolicyEnabled(_, let enabled):
            return enabled ? "It takes effect immediately." : "It stops being enforced immediately."
        case .setPolicyLogging:
            return "Logging changes apply immediately."
        }
    }
}

struct AISettingsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var endpoint = AISettings.load().endpoint
    @State private var model = AISettings.load().model
    @State private var key = AIKey.read()

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Model").titleFont(18)
            Text(
                "Any OpenAI-compatible endpoint: Ollama on this Mac (http://127.0.0.1:11434), another machine on your network, or a cloud API (key required)."
            )
            .smallText()
            Grid(alignment: .leading, verticalSpacing: 10) {
                GridRow {
                    Text("Endpoint")
                    TextField("http://127.0.0.1:11434", text: $endpoint).inputStyle()
                }
                GridRow {
                    Text("Model")
                    TextField("qwen3:4b", text: $model).inputStyle()
                }
                GridRow {
                    Text("API key")
                    SecureField("not needed for local models", text: $key).inputStyle()
                }
            }
            HStack(spacing: 10) {
                Button("Save") {
                    AISettings(endpoint: endpoint, model: model).save()
                    AIKey.write(key)
                    dismiss()
                }
                .buttonStyle(Primary())
                Button("Cancel") { dismiss() }.buttonStyle(Quiet())
            }
        }
        .padding(24)
        .frame(width: 560)
    }
}

// MARK: - Bits

struct UniFiCard<Content: View>: View {
    let title: String
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).smallText()
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .panel()
    }
}

struct UniFiRow: View {
    let title: String
    var subtitle: String = ""
    var badge: String?
    var badgeTint: Color = .dim

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title).titleFont(13)
                if !subtitle.isEmpty { Text(subtitle).smallText() }
            }
            Spacer(minLength: 8)
            if let badge {
                Text(badge).font(.ui(12)).foregroundStyle(badgeTint)
            }
        }
        .padding(.vertical, 9)
        .padding(.horizontal, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .panel(10, radius: 14)
    }
}

struct UniFiFilterField: View {
    @Binding var text: String
    var placeholder: String

    var body: some View {
        TextField(placeholder, text: $text).inputStyle()
    }
}

struct UniFiDetailRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(label).smallText()
            Spacer(minLength: 12)
            Text(value).font(.ui(13)).foregroundStyle(Color.ink).multilineTextAlignment(.trailing)
        }
    }
}

enum UniFiFormat {
    static func duration(_ seconds: Int64?) -> String {
        guard let s = seconds, s > 0 else { return "—" }
        let days = s / 86400, hours = (s % 86400) / 3600, minutes = (s % 3600) / 60
        if days > 0 { return "\(days)d \(hours)h" }
        if hours > 0 { return "\(hours)h \(minutes)m" }
        return "\(minutes)m"
    }

    static func rate(_ bps: Int64?) -> String {
        guard let b = bps else { return "—" }
        if b >= 1_000_000_000 { return String(format: "%.2f Gbps", Double(b) / 1_000_000_000) }
        if b >= 1_000_000 { return String(format: "%.1f Mbps", Double(b) / 1_000_000) }
        if b >= 1000 { return String(format: "%.1f Kbps", Double(b) / 1000) }
        return "\(b) bps"
    }

    static func percent(_ value: Double?) -> String {
        guard let v = value else { return "—" }
        return String(format: "%.1f%%", v)
    }

    static func load(_ stats: UniFiDeviceStatistics) -> String {
        guard let a = stats.loadAverage1Min, let b = stats.loadAverage5Min, let c = stats.loadAverage15Min else {
            return "—"
        }
        return String(format: "%.2f / %.2f / %.2f", a, b, c)
    }

    static func date(_ iso: String?) -> String {
        guard let iso, !iso.isEmpty else { return "—" }
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = formatter.date(from: iso) ?? ISO8601DateFormatter().date(from: iso) {
            return date.formatted(date: .abbreviated, time: .shortened)
        }
        return iso
    }
}
