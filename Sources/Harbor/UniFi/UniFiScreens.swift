import SwiftUI

/// The app shell: a sidebar of sections beside the selected screen.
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
        NavigationSplitView {
            sidebar
        } detail: {
            detail
        }
        .navigationSplitViewStyle(.balanced)
        .task { if store.site == nil { await store.load() } }
    }

    private var sidebar: some View {
        List(selection: $tab) {
            Section {
                sidebarRow(.overview)
            } header: {
                HStack(spacing: 8) {
                    AppMark(size: 22)
                    Wordmark(size: 14)
                }
                .padding(.vertical, 6)
            }
            Section("Network") {
                sidebarRow(.activity)
                sidebarRow(.devices)
                sidebarRow(.clients)
                sidebarRow(.networks)
                sidebarRow(.hotspot)
                sidebarRow(.vpn)
            }
            Section("Security") {
                sidebarRow(.firewall)
                sidebarRow(.acl)
                sidebarRow(.dns)
                sidebarRow(.traffic)
            }
            Section {
                sidebarRow(.assistant)
            }
            Section("Console") {
                LabeledContent("Site") {
                    Text(store.site?.name ?? "—").font(.ui(12, .semibold))
                }
                LabeledContent("Devices") {
                    Text("\(store.onlineDevices) / \(store.devices.count)").font(.ui(12))
                }
                if let refreshed = store.refreshed {
                    LabeledContent("Updated") {
                        Text(refreshed.formatted(date: .omitted, time: .shortened)).font(.ui(12))
                    }
                }
            }
        }
        .listStyle(.sidebar)
        .navigationSplitViewColumnWidth(min: 200, ideal: 220, max: 260)
    }

    private func sidebarRow(_ item: UniFiStore.Tab) -> some View {
        HStack(spacing: 6) {
            Label(item.rawValue, systemImage: item.symbol)
            Spacer(minLength: 4)
            if let count = sidebarCount(item), count > 0 {
                Text("\(count)").font(.ui(11, .medium)).foregroundStyle(.secondary).monospacedDigit()
            }
        }
        .tag(item)
    }

    private func sidebarCount(_ item: UniFiStore.Tab) -> Int? {
        switch item {
        case .devices: return store.devices.count
        case .clients: return store.clients.count
        case .firewall: return store.policies.count
        case .acl: return store.aclRules.count
        case .dns: return store.dnsPolicies.count
        case .traffic: return store.trafficLists.count
        case .hotspot: return store.vouchers.count + store.guests.count
        default: return nil
        }
    }

    private var detail: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(tab.rawValue).font(Brand.display(26, .bold)).foregroundStyle(Color.ink)
                    Text(tab.blurb).smallText()
                }
                if let writeError = store.writeError {
                    Notice(message: writeError, icon: "exclamationmark.triangle.fill", tint: .coral)
                }
                if let error = store.error {
                    Notice(message: error, icon: "exclamationmark.triangle.fill", tint: .amber)
                }
                if store.site == nil && store.loading {
                    ProgressView().padding(.top, 40)
                } else if store.site == nil, let error = store.error {
                    EmptyCard(image: "wifi.exclamationmark", title: "Could not load data", hint: error)
                } else if store.site == nil {
                    EmptyCard(
                        image: "network", title: "No data yet", hint: "Press Reload to fetch data from the console.")
                } else {
                    content
                }
            }
            .padding(.horizontal, 26)
            .padding(.vertical, 20)
            .frame(maxWidth: 1150, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background { Ambient(tone: Brand.teal, strength: 1.0).ignoresSafeArea() }
        .navigationTitle(store.site?.name ?? "uSentry")
        .navigationSubtitle(tab.rawValue)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Reload", systemImage: "arrow.clockwise") { Task { await store.load() } }
                    .labelStyle(.iconOnly)
                    .disabled(store.loading)
                    .keyboardShortcut("r", modifiers: .command)
                    .help("Reload from the console")
            }
            if store.loading {
                ToolbarItem(placement: .primaryAction) { ProgressView().controlSize(.small) }
            }
        }
    }

    @ViewBuilder private var content: some View {
        switch tab {
        case .overview: UniFiOverviewScreen(store: store, open: { tab = $0 })
        case .devices: UniFiDevicesScreen(store: store)
        case .clients: UniFiClientsScreen(store: store)
        case .networks: UniFiNetworksScreen(store: store)
        case .firewall: UniFiFirewallScreen(store: store)
        case .acl: UniFiACLScreen(store: store)
        case .dns: UniFiDNSScreen(store: store)
        case .traffic: UniFiTrafficScreen(store: store)
        case .hotspot: UniFiHotspotScreen(store: store)
        case .vpn: UniFiVPNScreen(store: store)
        case .activity: UniFiTrafficScreen(store: store)
        case .assistant: UniFiAssistantScreen(store: store, assistant: assistant)
        }
    }
}

// MARK: - Overview

struct UniFiStat: View {
    let icon: String
    let label: String
    let value: String
    var detail: String?
    var tint: Color = .accent
    var go: (() -> Void)?

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            IconBox(name: icon, tint: tint, size: 36)
            VStack(alignment: .leading, spacing: 2) {
                Text(label).smallText()
                Text(value)
                    .font(Brand.display(21, .semibold)).foregroundStyle(Color.ink)
                    .lineLimit(1).minimumScaleFactor(0.65)
                if let detail, !detail.isEmpty {
                    Text(detail).smallText().lineLimit(1)
                }
            }
            Spacer(minLength: 0)
        }
        .contentShape(Rectangle())
        .onTapGesture { go?() }
        .panel()
    }
}

struct UniFiOverviewScreen: View {
    var store: UniFiStore
    var open: (UniFiStore.Tab) -> Void = { _ in }

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 235), spacing: 14)], spacing: 14) {
            UniFiStat(
                icon: "building.2", label: "Site", value: store.site?.name ?? "—",
                detail: store.site?.internalReference)
            UniFiStat(
                icon: "globe", label: "WAN", value: "\(store.wans.count)",
                detail: store.wans.map(\.name).joined(separator: ", "), tint: .ice, go: { open(.networks) })
            UniFiStat(
                icon: "network", label: "Devices", value: "\(store.onlineDevices) / \(store.devices.count)",
                detail: "online / total", go: { open(.devices) })
            UniFiStat(
                icon: "laptopcomputer", label: "Clients", value: "\(store.clients.count)", tint: .ice,
                go: { open(.clients) })
            UniFiStat(
                icon: "wifi", label: "Wi-Fi", value: "\(store.wifi.count)",
                detail: "\(store.wifi.filter { $0.enabled != false }.count) enabled", go: { open(.networks) })
            UniFiStat(
                icon: "lan", label: "Networks", value: "\(store.networks.count)", go: { open(.networks) })
            UniFiStat(
                icon: "shield.lefthalf.filled", label: "Firewall policies",
                value: "\(store.enabledPolicies) / \(store.policies.count)", detail: "enabled / total", tint: .coral,
                go: { open(.firewall) })
            UniFiStat(
                icon: "square.stack.3d.up", label: "Firewall zones", value: "\(store.zones.count)", tint: .coral,
                go: { open(.firewall) })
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
            SearchBox(text: $query, hint: "Filter devices")
            ForEach(filtered) { device in
                Button { selected = device } label: { UniFiDeviceRow(device: device) }
                    .buttonStyle(.plain)
            }
            if filtered.isEmpty { Text("No devices match the filter.").smallText() }
        }
        .sheet(item: $selected) { device in DeviceDetailSheet(store: store, device: device) }
    }
}

struct UniFiDeviceRow: View {
    let device: UniFiDevice

    private var online: Bool { device.state == "ONLINE" }

    private var symbol: String {
        let model = device.model.uppercased()
        if model.contains("UDM") || model.contains("UXG") || model.contains("UGW") || model.contains("UDR") {
            return "shield.lefthalf.filled"
        }
        if model.contains("AP") || model.hasPrefix("U6") || model.hasPrefix("U7") || model.contains("UHD") {
            return "wifi"
        }
        if model.contains("SW") || model.contains("FLEX") { return "network" }
        return "cpu"
    }

    var body: some View {
        RowHover {
            HStack(spacing: 12) {
                IconBox(name: symbol, tint: online ? .accent : .dim, size: 32)
                VStack(alignment: .leading, spacing: 2) {
                    Text(device.name).titleFont(13)
                    Text(
                        [device.model, device.ipAddress, device.firmwareVersion].compactMap { $0 }
                            .joined(separator: " · ")
                    ).smallText()
                }
                Spacer(minLength: 8)
                Badge(title: device.state ?? "—", tone: online ? .lime : .dim)
            }
        }
    }
}

/// The sheet for one device: detail plus the latest statistics.
struct DeviceDetailSheet: View {
    var store: UniFiStore
    let device: UniFiDevice
    @State private var detail: UniFiDeviceDetail?
    @State private var stats: UniFiDeviceStatistics?
    @State private var error: String?
    @State private var confirmRestart = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 12) {
                    IconBox(name: "network", tint: .accent, size: 42)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(device.name).font(Brand.display(20, .bold)).foregroundStyle(Color.ink)
                        Text(device.model).smallText()
                    }
                }
                if let error {
                    Text(error).font(.ui(12)).foregroundStyle(Color.coral)
                }
                if let detail {
                    VStack(alignment: .leading, spacing: 8) {
                        UniFiDetailRow(label: "State", value: detail.state ?? "—")
                        UniFiDetailRow(label: "IP address", value: detail.ipAddress ?? "—")
                        UniFiDetailRow(label: "MAC address", value: detail.macAddress ?? "—")
                        UniFiDetailRow(label: "Firmware", value: detail.firmwareVersion ?? "—")
                        UniFiDetailRow(
                            label: "Update available", value: detail.firmwareUpdatable == true ? "Yes" : "No")
                        UniFiDetailRow(label: "Adopted", value: UniFiFormat.date(detail.adoptedAt))
                        UniFiDetailRow(label: "Provisioned", value: UniFiFormat.date(detail.provisionedAt))
                    }
                    .panel()
                } else if error == nil {
                    ProgressView().controlSize(.small)
                }
                if let stats {
                    Text("Statistics").eyebrow()
                    VStack(alignment: .leading, spacing: 8) {
                        UniFiDetailRow(label: "Uptime", value: UniFiFormat.duration(stats.uptimeSec))
                        UniFiDetailRow(label: "CPU", value: UniFiFormat.percent(stats.cpuUtilizationPct))
                        UniFiDetailRow(label: "Memory", value: UniFiFormat.percent(stats.memoryUtilizationPct))
                        UniFiDetailRow(label: "Load (1 / 5 / 15 min)", value: UniFiFormat.load(stats))
                        UniFiDetailRow(label: "Uplink TX", value: UniFiFormat.rate(stats.uplink?.txRateBps))
                        UniFiDetailRow(label: "Uplink RX", value: UniFiFormat.rate(stats.uplink?.rxRateBps))
                        UniFiDetailRow(label: "Last heartbeat", value: UniFiFormat.date(stats.lastHeartbeatAt))
                    }
                    .panel()
                }
                Divider()
                HStack(spacing: 10) {
                    Button("Restart device") { confirmRestart = true }
                        .buttonStyle(Quiet())
                        .disabled(store.writing)
                    if store.writing { ProgressView().controlSize(.small) }
                    Spacer()
                }
                if let writeError = store.writeError {
                    Text(writeError).font(.ui(12)).foregroundStyle(Color.coral)
                }
            }
            .padding(22)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Color.page)
        .frame(width: 520, height: 560)
        .task { await load() }
        .confirmationDialog(
            "Restart \(device.name)?", isPresented: $confirmRestart, titleVisibility: .visible
        ) {
            Button("Restart", role: .destructive) { Task { _ = await store.restartDevice(device) } }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The device reboots and its network drops for about a minute.")
        }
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
            SearchBox(text: $query, hint: "Filter clients")
            ForEach(filtered) { client in
                Button { selected = client } label: { UniFiClientRow(client: client) }
                    .buttonStyle(.plain)
            }
            if filtered.isEmpty { Text("No clients match the filter.").smallText() }
        }
        .sheet(item: $selected) { client in ClientDetailSheet(store: store, client: client) }
    }
}

struct UniFiClientRow: View {
    let client: UniFiClientInfo

    private var symbol: String {
        switch client.type {
        case "WIRELESS": return "wifi"
        case "WIRED": return "cable.connector"
        case "TELEPORT": return "lock.shield"
        default: return "laptopcomputer"
        }
    }

    var body: some View {
        RowHover {
            HStack(spacing: 12) {
                IconBox(name: symbol, tint: .ice, size: 32)
                VStack(alignment: .leading, spacing: 2) {
                    Text(client.name ?? client.macAddress ?? client.id).titleFont(13)
                    Text([client.type, client.ipAddress, client.macAddress].compactMap { $0 }.joined(separator: " · "))
                        .smallText()
                }
                Spacer(minLength: 8)
            }
        }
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
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 12) {
                    IconBox(name: "laptopcomputer", tint: .ice, size: 42)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(shown.name ?? shown.macAddress ?? "Client")
                            .font(Brand.display(20, .bold)).foregroundStyle(Color.ink)
                        Text(shown.type ?? "").smallText()
                    }
                }
                VStack(alignment: .leading, spacing: 8) {
                    UniFiDetailRow(label: "IP address", value: shown.ipAddress ?? "—")
                    UniFiDetailRow(label: "MAC address", value: shown.macAddress ?? "—")
                    UniFiDetailRow(label: "Connected at", value: UniFiFormat.date(shown.connectedAt))
                    UniFiDetailRow(label: "Uplink device", value: shown.uplinkDeviceId ?? "—")
                    UniFiDetailRow(label: "Client ID", value: shown.clientID ?? "— (Teleport peer)")
                }
                .panel()
            }
            .padding(22)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Color.page)
        .frame(width: 480, height: 360)
        .task {
            if let found = try? await store.clientDetail(client) { detail = found }
        }
    }
}

// MARK: - Networks & Wi-Fi

struct UniFiNetworksScreen: View {
    var store: UniFiStore

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Networks").eyebrow()
            ForEach(store.networks) { network in
                RowHover {
                    HStack(spacing: 12) {
                        IconBox(name: "lan", tint: .accent, size: 32)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(network.name).titleFont(13)
                            Text(
                                [
                                    "VLAN \(network.vlanId.map(String.init) ?? "—")", network.management,
                                    network.isDefault == true ? "default" : nil,
                                ].compactMap { $0 }.joined(separator: " · ")
                            ).smallText()
                        }
                        Spacer(minLength: 8)
                        Badge(
                            title: network.enabled == false ? "disabled" : "enabled",
                            tone: network.enabled == false ? .dim : .lime)
                    }
                }
            }
            Text("Wi-Fi").eyebrow().padding(.top, 8)
            ForEach(store.wifi) { broadcast in
                RowHover {
                    HStack(spacing: 12) {
                        IconBox(name: "wifi", tint: broadcast.enabled == false ? .dim : .accent, size: 32)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(broadcast.name).titleFont(13)
                            Text(
                                [
                                    broadcast.type, broadcast.securityConfiguration?.type,
                                    broadcast.broadcastingFrequenciesGHz.map {
                                        $0.map { "\($0) GHz" }.joined(separator: ", ")
                                    },
                                ].compactMap { $0 }.joined(separator: " · ")
                            ).smallText()
                        }
                        Spacer(minLength: 8)
                        Badge(
                            title: broadcast.enabled == false ? "disabled" : "enabled",
                            tone: broadcast.enabled == false ? .dim : .lime)
                    }
                }
            }
        }
    }
}

// MARK: - Firewall

struct UniFiFirewallScreen: View {
    var store: UniFiStore
    @State private var query = ""
    @State private var selected: UniFiFirewallPolicy?
    @State private var creating = false

    private func zoneName(_ id: String?) -> String {
        guard let id else { return "Any" }
        return store.zones.first { $0.id == id }?.name ?? "—"
    }

    private var filtered: [UniFiFirewallPolicy] {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard !q.isEmpty else { return store.policiesByIndex }
        return store.policiesByIndex.filter { policy in
            [
                policy.name, policy.action.type ?? "", "\(policy.index)",
                zoneName(policy.source?.zoneId), zoneName(policy.destination?.zoneId),
            ].contains { $0.lowercased().contains(q) }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SearchBox(text: $query, hint: "Filter policies by name, action or zone")
            HStack {
                Text(
                    filtered.count == store.policiesByIndex.count
                        ? "Policies" : "Policies (\(filtered.count) of \(store.policiesByIndex.count))"
                ).eyebrow()
                Spacer()
                Button("New rule") { creating = true }.buttonStyle(Primary())
                    .sheet(isPresented: $creating) { NewPolicySheet(store: store) }
            }
            ForEach(filtered) { policy in
                Button { selected = policy } label: {
                    RowHover {
                        HStack(spacing: 12) {
                            IconBox(
                                name: "shield.lefthalf.filled",
                                tint: policy.action.type == "BLOCK" ? .coral : .lime, size: 32)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(policy.name).titleFont(13)
                                Text(
                                    "\(policy.index) · \(zoneName(policy.source?.zoneId)) → \(zoneName(policy.destination?.zoneId))"
                                ).smallText()
                            }
                            Spacer(minLength: 8)
                            Badge(
                                title: policy.action.type ?? "—",
                                tone: policy.action.type == "BLOCK" ? .coral : .lime)
                            Badge(title: policy.enabled ? "on" : "off", tone: policy.enabled ? .lime : .dim)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
            if filtered.isEmpty { Text("No policies match the filter.").smallText() }
            Text("Zones").eyebrow().padding(.top, 8)
            ForEach(store.zones) { zone in
                RowHover {
                    HStack(spacing: 12) {
                        IconBox(name: "square.stack.3d.up", tint: .ice, size: 32)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(zone.name).titleFont(13)
                            Text(zone.networkIds.count == 1 ? "1 network" : "\(zone.networkIds.count) networks")
                                .smallText()
                        }
                        Spacer(minLength: 8)
                    }
                }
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
    @State private var duplicating = false

    private var live: UniFiFirewallPolicy { store.policies.first { $0.id == policy.id } ?? policy }

    private func zoneName(_ id: String?) -> String {
        guard let id else { return "Any" }
        return store.zones.first { $0.id == id }?.name ?? id
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 12) {
                    IconBox(
                        name: "shield.lefthalf.filled", tint: live.action.type == "BLOCK" ? .coral : .lime, size: 42)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(live.name).font(Brand.display(20, .bold)).foregroundStyle(Color.ink)
                        Text("\(live.action.type ?? "—") · Rule \(live.index)").smallText()
                    }
                }
                VStack(alignment: .leading, spacing: 8) {
                    UniFiDetailRow(label: "Source zone", value: zoneName(live.source?.zoneId))
                    UniFiDetailRow(label: "Destination zone", value: zoneName(live.destination?.zoneId))
                    UniFiDetailRow(label: "Origin", value: live.metadata?.origin ?? "—")
                }
                .panel()
                VStack(alignment: .leading, spacing: 12) {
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
                }
                .panel()
                Button("Duplicate…") { duplicating = true }.buttonStyle(Quiet())
                    .sheet(isPresented: $duplicating) { NewPolicySheet(store: store, template: live) }
                if store.writing { ProgressView().controlSize(.small) }
                if let writeError = store.writeError {
                    Text(writeError).font(.ui(12)).foregroundStyle(Color.coral)
                }
            }
            .padding(22)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Color.page)
        .frame(width: 520, height: 520)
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

// MARK: - Access control, DNS, traffic, hotspot

/// A list whose items come straight from an endpoint with an undocumented item schema.
struct UniFiRecordList: View {
    let icon: String
    let title: String
    let records: [UniFiRecord]
    let emptyTitle: String
    let emptyHint: String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).eyebrow()
            if records.isEmpty {
                EmptyCard(image: icon, title: emptyTitle, hint: emptyHint)
            } else {
                ForEach(records) { record in
                    RowHover {
                        HStack(spacing: 12) {
                            IconBox(name: icon, tint: .ice, size: 32)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(record.title).titleFont(13)
                                if !record.subtitle.isEmpty { Text(record.subtitle).smallText() }
                            }
                            Spacer(minLength: 8)
                            if let enabled = record.enabled {
                                Badge(title: enabled ? "enabled" : "disabled", tone: enabled ? .lime : .dim)
                            }
                        }
                    }
                }
            }
        }
    }
}

struct UniFiACLScreen: View {
    var store: UniFiStore

    var body: some View {
        UniFiRecordList(
            icon: "list.bullet.rectangle", title: "ACL rules", records: store.aclRules,
            emptyTitle: "No ACL rules", emptyHint: "ACL rules created in the UniFi Network app appear here.")
    }
}

struct UniFiDNSScreen: View {
    var store: UniFiStore

    var body: some View {
        UniFiRecordList(
            icon: "globe.badge.chevron.backward", title: "DNS policies", records: store.dnsPolicies,
            emptyTitle: "No DNS policies", emptyHint: "Local DNS policies appear here.")
    }
}

struct UniFiTrafficScreen: View {
    var store: UniFiStore

    var body: some View {
        UniFiRecordList(
            icon: "square.stack.3d.down.right", title: "Traffic matching lists", records: store.trafficLists,
            emptyTitle: "No traffic lists", emptyHint: "Traffic matching lists appear here.")
    }
}

struct UniFiHotspotScreen: View {
    var store: UniFiStore

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            UniFiRecordList(
                icon: "ticket", title: "Vouchers", records: store.vouchers,
                emptyTitle: "No vouchers", emptyHint: "Hotspot vouchers generated in the UniFi Network app appear here.")
            UniFiRecordList(
                icon: "person.2", title: "Guests", records: store.guests,
                emptyTitle: "No authorized guests", emptyHint: "Guests authorized through the hotspot appear here.")
        }
    }
}

struct UniFiVPNScreen: View {
    var store: UniFiStore

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            UniFiRecordList(
                icon: "lock.shield", title: "VPN servers", records: store.vpnServers,
                emptyTitle: "No VPN servers",
                emptyHint: "VPN servers created on the console (WireGuard, L2TP, OpenVPN) appear here.")
            UniFiRecordList(
                icon: "arrow.left.arrow.right.circle", title: "Site-to-site tunnels", records: store.vpnTunnels,
                emptyTitle: "No site-to-site tunnels", emptyHint: "Site-to-site VPN tunnels appear here.")
        }
    }
}

// MARK: - Assistant

struct UniFiAssistantScreen: View {
    var store: UniFiStore
    var assistant: AIAssistant
    @State private var draft = ""
    @State private var showSettings = false
    @State private var showContext = false

    private var trimmed: String { draft.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var canSend: Bool { !trimmed.isEmpty && !assistant.sending }
    private var settings: AISettings { AISettings.load() }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Label(settings.provider.title, systemImage: settings.provider.symbol).smallText()
                Text("· \(settings.model)" + (settings.authMode == .oauth ? " · OAuth" : "")).smallText()
                Spacer()
                Button("What the AI sees") { showContext = true }.buttonStyle(Quiet())
                    .sheet(isPresented: $showContext) {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("What the AI gets").font(Brand.display(18, .bold)).foregroundStyle(Color.ink)
                            Text("The request text sent with your question. No API key or OAuth token is included.")
                                .smallText()
                            ScrollView {
                                Text(assistant.context(store))
                                    .font(.system(size: 11.5, design: .monospaced)).foregroundStyle(Color.ink)
                                    .textSelection(.enabled)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .padding(10)
                            .background(RoundedRectangle(cornerRadius: 10).fill(Brand.slate.opacity(0.4)))
                        }
                        .padding(20).background(Color.page).frame(width: 620, height: 460)
                    }
                Button("Model settings…") { showSettings = true }.buttonStyle(Quiet())
            }
            if assistant.turns.isEmpty {
                EmptyCard(
                    image: "sparkles", title: "Ask about your network",
                    hint:
                        "Ask a question, or describe a change — uSentry asks the model for a plan, you review each change, and only then is it sent to the console."
                )
                suggestions
            }
            ForEach(assistant.turns) { turn in
                UniFiAssistantTurn(turn: turn, store: store, assistant: assistant)
            }
            if assistant.sending {
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small)
                    Text("Thinking…").smallText()
                }
            }
            composer
        }
        .sheet(isPresented: $showSettings) { AISettingsSheet() }
    }

    private var suggestions: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Try").eyebrow()
            HStack(spacing: 8) {
                suggestion("Make my home network more secure")
                suggestion("Which devices are offline?")
                suggestion("Block the guest network from the internet")
            }
        }
    }

    private func suggestion(_ text: String) -> some View {
        Button {
            draft = text
            send()
        } label: {
            Text(text).font(.ui(12, .medium)).foregroundStyle(Color.ink)
                .padding(.horizontal, 12).padding(.vertical, 7)
                .background(Capsule().fill(Brand.slate.opacity(0.45)))
                .overlay(Capsule().strokeBorder(Brand.teal.opacity(0.25)))
        }
        .buttonStyle(.plain)
    }

    private var composer: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                TextField("Make my home network more secure", text: $draft)
                    .textFieldStyle(.plain).font(.ui(14)).foregroundStyle(Color.ink)
                    .onSubmit { send() }
                Button { send() } label: {
                    Image(systemName: "arrow.up").font(.system(size: 13, weight: .bold)).foregroundStyle(.white)
                        .frame(width: 30, height: 30)
                        .background(Circle().fill(canSend ? Brand.teal : Brand.slate.opacity(0.8)))
                }
                .buttonStyle(.plain)
                .disabled(!canSend)
                .help("Send")
            }
            .padding(.leading, 16).padding(.trailing, 6).padding(.vertical, 6)
            .background(Capsule().fill(Brand.slate.opacity(0.45)))
            .overlay(Capsule().strokeBorder(Brand.teal.opacity(0.25)))
            Text("AI can be wrong. Nothing changes until you apply it.").smallText()
        }
        .padding(.top, 4)
    }

    private func send() {
        guard canSend else { return }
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
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Spacer()
                Text(turn.prompt)
                    .font(.ui(13)).foregroundStyle(Color.ink)
                    .padding(.horizontal, 14).padding(.vertical, 8)
                    .background(Brand.slate.opacity(0.8), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            if !turn.reply.isEmpty {
                Text(turn.reply).font(.ui(13)).foregroundStyle(Color.ink).lineSpacing(2)
            }
            if let error = turn.error { Text(error).font(.ui(12)).foregroundStyle(Color.coral) }
            ForEach(Array(turn.proposals.enumerated()), id: \.element.id) { index, item in
                UniFiProposalCard(number: index + 1, item: item, turnID: turn.id, store: store, assistant: assistant)
            }
            if turn.proposals.count > 1 {
                Text("\(turn.proposals.count) actions found").smallText()
            }
        }
    }
}

/// One suggested change: numbered kind line, title, label rows, the model's why, and the review flow.
struct UniFiProposalCard: View {
    let number: Int
    let item: AIAssistant.Proposal
    let turnID: UUID
    var store: UniFiStore
    var assistant: AIAssistant

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 10) {
                IconBox(name: icon, tint: tint, size: 32)
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(number). \(kindTitle)").smallText()
                    Text(title).titleFont(14)
                }
            }
            VStack(alignment: .leading, spacing: 4) {
                ForEach(rows, id: \.0) { row in
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text(row.0).smallText().frame(width: 70, alignment: .leading)
                        Text(row.1).font(.ui(12, .semibold)).foregroundStyle(Color.ink)
                    }
                }
            }
            if !item.proposal.why.isEmpty {
                Text(item.proposal.why).smallText().fixedSize(horizontal: false, vertical: true)
            }
            footer
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Brand.slate.opacity(0.35)))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Color.white.opacity(0.06)))
    }

    @ViewBuilder private var footer: some View {
        switch item.phase {
        case .review:
            Button { assistant.review(turnID, item.id) } label: {
                Text("Review").font(.ui(13, .semibold)).foregroundStyle(Color.ink)
                    .frame(maxWidth: .infinity).padding(.vertical, 7)
                    .background(Capsule().fill(Brand.slate.opacity(0.7)))
            }
            .buttonStyle(.plain)
        case .reviewing:
            HStack(spacing: 8) {
                Button { Task { await assistant.apply(turnID, item.id, store: store) } } label: {
                    Text("Apply change").font(.ui(13, .semibold)).foregroundStyle(.white)
                        .frame(maxWidth: .infinity).padding(.vertical, 7)
                        .background(Capsule().fill(Brand.teal))
                }
                .buttonStyle(.plain)
                .disabled(store.writing)
                Button { assistant.cancelReview(turnID, item.id) } label: {
                    Text("Cancel").font(.ui(13, .medium)).foregroundStyle(Color.ink)
                        .padding(.horizontal, 14).padding(.vertical, 7)
                        .background(Capsule().fill(Brand.slate.opacity(0.5)))
                }
                .buttonStyle(.plain)
            }
        case .applying:
            HStack(spacing: 8) {
                ProgressView().controlSize(.small)
                Text("Applying…").smallText()
            }
        case .done:
            HStack(spacing: 8) {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.lime)
                Text("Done").font(.ui(13, .semibold)).foregroundStyle(Color.ink)
            }
        case .failed(let message):
            Text(message).font(.ui(12)).foregroundStyle(Color.coral).fixedSize(horizontal: false, vertical: true)
        }
    }

    private var kind: AIProposal.Kind { item.proposal.kind }

    private var icon: String {
        switch kind {
        case .createPolicy: return "shield.lefthalf.filled"
        case .setPolicyEnabled: return "power"
        case .setPolicyLogging: return "doc.text"
        case .updatePolicy: return "pencil"
        case .deletePolicy: return "trash"
        case .restartDevice: return "arrow.clockwise.circle"
        }
    }

    private var tint: Color {
        switch kind {
        case .createPolicy(let p): return p.actionType == "BLOCK" ? .coral : .lime
        case .setPolicyEnabled: return .accent
        case .setPolicyLogging: return .ice
        case .updatePolicy: return .accent
        case .deletePolicy: return .coral
        case .restartDevice: return .amber
        }
    }

    private var kindTitle: String {
        switch kind {
        case .createPolicy: return "New firewall policy"
        case .setPolicyEnabled, .setPolicyLogging: return "Edit rule"
        case .updatePolicy: return "Edit rule"
        case .deletePolicy: return "Delete rule"
        case .restartDevice: return "Restart device"
        }
    }

    private var title: String {
        switch kind {
        case .createPolicy(let p): return p.name
        case .setPolicyEnabled(let name, _), .setPolicyLogging(let name, _): return name
        case .updatePolicy(let name, _, _, _, _), .deletePolicy(let name): return name
        case .restartDevice(let device): return device
        }
    }

    private var rows: [(String, String)] {
        switch kind {
        case .createPolicy(let p):
            return [
                ("Action", p.actionType),
                ("Zones", "\(p.sourceZone) → \(p.destinationZone)"),
                ("IP version", p.ipVersion),
                ("Logging", p.logging ? "On" : "Off"),
            ]
        case .setPolicyEnabled(let name, let enabled):
            return [("Policy", name), ("Enabled", enabled ? "On" : "Off")]
        case .setPolicyLogging(let name, let logging):
            return [("Policy", name), ("Logging", logging ? "On" : "Off")]
        case .updatePolicy(let policy, let newName, let actionType, let source, let destination):
            var rows: [(String, String)] = [("Policy", policy)]
            if let newName { rows.append(("New name", newName)) }
            if let actionType { rows.append(("Action", actionType)) }
            if let source { rows.append(("From zone", source)) }
            if let destination { rows.append(("To zone", destination)) }
            return rows
        case .deletePolicy(let policy):
            return [("Policy", policy)]
        case .restartDevice(let device):
            return [("Device", device)]
        }
    }
}

struct AISettingsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var provider = AISettings.load().provider
    @State private var endpoint = AISettings.load().endpoint
    @State private var model = AISettings.load().model
    @State private var authMode = AISettings.load().authMode
    @State private var key = AIKey.read(AISettings.load().provider)
    @State private var credential = AIKey.credential(for: AISettings.load().provider)
    @State private var signIn = OAuthSignIn()
    @State private var models: [String] = []
    @State private var loadingModels = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Model").font(Brand.display(20, .bold)).foregroundStyle(Color.ink)
            Text("Pick one, and switch whenever you like.").smallText()
            providerRow("On your network", AIProvider.localGroup)
            providerRow("Cloud", AIProvider.cloudGroup)
            VStack(alignment: .leading, spacing: 10) {
                UniFiField(label: "Endpoint") { TextField("http://127.0.0.1:11434", text: $endpoint) }
                UniFiField(label: "Model") {
                    HStack(spacing: 6) {
                        Picker("", selection: $model) {
                            ForEach(modelOptions, id: \.self) { name in
                                Text(name).tag(name)
                            }
                        }
                        .labelsHidden()
                        .disabled(modelOptions.isEmpty)
                        if loadingModels { ProgressView().controlSize(.small) }
                    }
                }
                if provider.supportsOAuth {
                    UniFiField(label: "Sign-in") {
                        Picker("", selection: $authMode) {
                            Text("API key").tag(AIAuthMode.apiKey)
                            Text("OAuth").tag(AIAuthMode.oauth)
                        }
                        .pickerStyle(.segmented).labelsHidden()
                        .onChange(of: authMode) { _, mode in
                            let next = AISettings(provider: provider, endpoint: endpoint, model: model, authMode: authMode)
                                .withAuthMode(mode)
                            model = next.model
                            persist()
                        }
                    }
                }
                if provider.supportsOAuth && authMode == .oauth {
                    oauthRow
                } else if provider.needsKey {
                    UniFiField(label: "API key") {
                        SecureField("paste your \(provider.title) API key", text: $key)
                    }
                }
            }
            .panel()
            Text(
                "Passwords and keys are never sent — the AI sees settings such as rules and device names, not your API key."
            )
            .smallText()
            HStack(spacing: 10) {
                Button("Save") { save() }.buttonStyle(Primary())
                Button("Cancel") { dismiss() }.buttonStyle(Quiet())
            }
        }
        .padding(22)
        .background(Color.page)
        .frame(width: 640)
        .task(id: catalogKey) { await loadModels() }
        .onChange(of: model) { _, _ in persist() }
        .onAppear {
            // A sign-in exists (stored or from the provider's CLI) but no API key: use OAuth.
            if provider.supportsOAuth, authMode == .apiKey, key.isEmpty, credential != nil {
                let next = AISettings(provider: provider, endpoint: endpoint, model: model, authMode: authMode)
                    .withAuthMode(.oauth)
                authMode = .oauth
                model = next.model
                persist()
            }
        }
    }

    private var catalogKey: String {
        "\(provider.rawValue)|\(authMode.rawValue)|\(String(credential?.accessToken.prefix(8) ?? ""))|\(String(key.prefix(6)))"
    }

    /// The dropdown entries: the fetched list when there is one, plus the selected model if it is not in it.
    private var modelOptions: [String] {
        var list = models.isEmpty ? AIModelCatalog.suggested(provider, authMode) : models
        if !model.isEmpty, !list.contains(model) { list.insert(model, at: 0) }
        return list
    }

    private func loadModels() async {
        loadingModels = true
        defer { loadingModels = false }
        models = await AIModelCatalog.fetch(provider, mode: authMode, credential: credential, apiKey: key)
    }

    private func providerRow(_ title: String, _ providers: [AIProvider]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).eyebrow()
            HStack(spacing: 10) {
                ForEach(providers) { option in
                    Button { select(option) } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            Image(systemName: option.symbol).font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(option == provider ? Brand.teal : .secondary)
                            Spacer(minLength: 0)
                            Text(option.title).titleFont(13)
                            Text(option.subtitle).smallText().lineLimit(2)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, minHeight: 96, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous).fill(
                                Brand.slate.opacity(option == provider ? 0.9 : 0.4))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(
                                option == provider ? Brand.teal.opacity(0.6) : Color.clear)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    @ViewBuilder private var oauthRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: credential == nil ? "person.crop.circle.badge.questionmark" : "checkmark.seal.fill")
                    .foregroundStyle(credential == nil ? Color.secondary : Color.lime)
                Text(credential == nil ? "Not signed in" : "Signed in — \(credential?.label ?? provider.title)")
                    .font(.ui(12, .medium)).foregroundStyle(Color.ink)
                Spacer()
            }
            HStack(spacing: 8) {
                Button(signIn.state(provider) == .waiting ? "Waiting for browser…" : "Sign in with \(provider.title)") {
                    Task {
                        await signIn.signIn(provider)
                        credential = AIKey.readCredential(provider)
                    }
                }
                .buttonStyle(Primary())
                .disabled(signIn.state(provider) == .waiting)
                Button("Use existing \(importName) sign-in") { importExisting() }
                    .buttonStyle(Quiet())
                    .disabled(OAuthImport.credential(provider) == nil)
            }
            if case .failed(let message) = signIn.state(provider) {
                Text(message).font(.ui(12)).foregroundStyle(Color.coral)
            }
            if case .waiting = signIn.state(provider) {
                Text("Finish in your browser, then come back here.").smallText()
            }
            Text("Signs in with your \(provider.title) subscription; the token stays in the Keychain.").smallText()
        }
        .padding(.top, 2)
    }

    private var importName: String {
        switch provider {
        case .chatgpt: return "Codex CLI"
        case .claude: return "Claude Code"
        case .gemini: return "Gemini CLI"
        default: return "CLI"
        }
    }

    private func importExisting() {
        guard let found = OAuthImport.credential(provider) else { return }
        AIKey.writeCredential(found, provider)
        credential = found
        authMode = .oauth
    }

    private func select(_ option: AIProvider) {
        let found = AIKey.credential(for: option)
        let next = AISettings(provider: provider, endpoint: endpoint, model: model, authMode: authMode)
            .selecting(option, hasCredential: found != nil)
        provider = next.provider
        endpoint = next.endpoint
        model = next.model
        authMode = next.authMode
        key = AIKey.read(option)
        credential = found
    }

    private func save() {
        persist()
        dismiss()
    }

    /// Writes the current choices; also called on every change so a pick takes effect immediately.
    private func persist() {
        if provider.needsKey, !key.isEmpty { AIKey.write(key, provider: provider) }
        AISettings(provider: provider, endpoint: endpoint, model: model, authMode: authMode).save()
    }
}

struct UniFiField<Content: View>: View {
    let label: String
    @ViewBuilder var content: Content

    var body: some View {
        HStack(spacing: 12) {
            Text(label).smallText().frame(width: 84, alignment: .leading)
            content.inputStyle()
        }
    }
}

// MARK: - New rule

/// Creates a firewall policy (or a copy of one). New rules start switched off, as in mSense.
struct NewPolicySheet: View {
    var store: UniFiStore
    var template: UniFiFirewallPolicy? = nil
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var actionType = "BLOCK"
    @State private var sourceZone = ""
    @State private var destinationZone = ""
    @State private var ipVersion = "IPV4_AND_IPV6"
    @State private var logging = false
    @State private var enabled = false
    @State private var ready = false

    private var canCreate: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty && !sourceZone.isEmpty && !destinationZone.isEmpty
            && !store.writing
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(template == nil ? "New firewall policy" : "Duplicate firewall policy")
                .font(Brand.display(20, .bold)).foregroundStyle(Color.ink)
            VStack(alignment: .leading, spacing: 10) {
                UniFiField(label: "Name") { TextField("Block guest internet", text: $name) }
                UniFiField(label: "Action") {
                    Picker("", selection: $actionType) {
                        Text("BLOCK").tag("BLOCK")
                        Text("ALLOW").tag("ALLOW")
                    }.labelsHidden()
                }
                UniFiField(label: "From zone") {
                    Picker("", selection: $sourceZone) {
                        ForEach(store.zones) { zone in Text(zone.name).tag(zone.id) }
                    }.labelsHidden()
                }
                UniFiField(label: "To zone") {
                    Picker("", selection: $destinationZone) {
                        ForEach(store.zones) { zone in Text(zone.name).tag(zone.id) }
                    }.labelsHidden()
                }
                UniFiField(label: "IP version") {
                    Picker("", selection: $ipVersion) {
                        Text("IPv4 & IPv6").tag("IPV4_AND_IPV6")
                        Text("IPv4").tag("IPV4")
                        Text("IPv6").tag("IPV6")
                    }.labelsHidden()
                }
                Toggle("Logging", isOn: $logging).toggleStyle(.switch)
                Toggle("Enabled right away", isOn: $enabled).toggleStyle(.switch)
            }
            .panel()
            Text("A new rule starts switched off. Turn it on here or later from the policy.").smallText()
            if let writeError = store.writeError {
                Text(writeError).font(.ui(12)).foregroundStyle(Color.coral)
            }
            HStack(spacing: 10) {
                Button("Create") { Task { await create() } }.buttonStyle(Primary()).disabled(!canCreate)
                Button("Cancel") { dismiss() }.buttonStyle(Quiet())
                if store.writing { ProgressView().controlSize(.small) }
            }
        }
        .padding(22)
        .background(Color.page)
        .frame(width: 520)
        .onAppear { if !ready { prefill(); ready = true } }
    }

    private func prefill() {
        if let template {
            name = template.name + " copy"
            actionType = template.action.type ?? "BLOCK"
            sourceZone = template.source?.zoneId ?? ""
            destinationZone = template.destination?.zoneId ?? ""
            logging = template.loggingEnabled ?? false
        } else {
            if sourceZone.isEmpty { sourceZone = store.zones.first?.id ?? "" }
            if destinationZone.isEmpty, store.zones.count > 1 { destinationZone = store.zones[1].id }
        }
    }

    private func create() async {
        let ok = await store.createPolicy(
            name: name.trimmingCharacters(in: .whitespaces), actionType: actionType, sourceZoneId: sourceZone,
            destinationZoneId: destinationZone, ipVersion: ipVersion, logging: logging, enabled: enabled)
        if ok { dismiss() }
    }
}

// MARK: - Search

/// ⌘K: searches devices, clients, policies and networks, and jumps to the matching section.
struct UniFiSearchSheet: View {
    var store: UniFiStore
    @Bindable var session: UniFiSession
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    private struct Hit: Identifiable {
        let id = UUID()
        let title: String
        let subtitle: String
        let symbol: String
        let tab: UniFiStore.Tab
    }

    private var hits: [Hit] {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard q.count >= 2 else { return [] }
        var out: [Hit] = []
        for device in store.devices
        where [device.name, device.model, device.ipAddress ?? ""].joined(separator: " ").lowercased().contains(q) {
            out.append(Hit(title: device.name, subtitle: "Device · \(device.model)", symbol: "network", tab: .devices))
        }
        for client in store.clients
        where [client.name ?? "", client.ipAddress ?? "", client.macAddress ?? ""].joined(separator: " ")
            .lowercased().contains(q)
        {
            out.append(
                Hit(
                    title: client.name ?? client.macAddress ?? "Client",
                    subtitle: "Client · \(client.ipAddress ?? "")", symbol: "laptopcomputer", tab: .clients))
        }
        for policy in store.policies where policy.name.lowercased().contains(q) {
            out.append(
                Hit(
                    title: policy.name, subtitle: "Firewall policy · \(policy.action.type ?? "")",
                    symbol: "shield.lefthalf.filled", tab: .firewall))
        }
        for network in store.networks where network.name.lowercased().contains(q) {
            out.append(Hit(title: network.name, subtitle: "Network", symbol: "lan", tab: .networks))
        }
        return Array(out.prefix(30))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            TextField("Search devices, clients, policies, networks…", text: $query).inputStyle()
            if hits.isEmpty {
                Text(query.trimmingCharacters(in: .whitespaces).count < 2 ? "Type at least two letters." : "No matches.")
                    .smallText()
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(hits) { hit in
                            Button {
                                session.tab = hit.tab
                                dismiss()
                            } label: {
                                RowHover {
                                    HStack(spacing: 10) {
                                        IconBox(name: hit.symbol, tint: .ice, size: 26)
                                        VStack(alignment: .leading, spacing: 1) {
                                            Text(hit.title).titleFont(13)
                                            Text(hit.subtitle).smallText()
                                        }
                                        Spacer()
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
        .padding(18)
        .background(Color.page)
        .frame(width: 560, height: 420)
    }
}

// MARK: - Bits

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

    static func bytes(_ value: Double?) -> String {
        guard let value, value > 0 else { return "0 B" }
        let units = ["B", "KB", "MB", "GB", "TB"]
        var v = value
        var i = 0
        while v >= 1024, i < units.count - 1 {
            v /= 1024
            i += 1
        }
        return String(format: i == 0 ? "%.0f %@" : "%.1f %@", v, units[i])
    }

    static func rate(bps: Double?) -> String {
        guard let b = bps else { return "—" }
        if b >= 1_000_000_000 { return String(format: "%.2f Gbps", b / 1_000_000_000) }
        if b >= 1_000_000 { return String(format: "%.1f Mbps", b / 1_000_000) }
        if b >= 1000 { return String(format: "%.1f Kbps", b / 1000) }
        return "\(Int(b)) bps"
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
