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
                sidebarRow(.devices)
                sidebarRow(.clients)
                sidebarRow(.networks)
                sidebarRow(.hotspot)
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
            Text(filtered.count == store.policiesByIndex.count ? "Policies" : "Policies (\(filtered.count) of \(store.policiesByIndex.count))").eyebrow()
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

// MARK: - Assistant

struct UniFiAssistantScreen: View {
    var store: UniFiStore
    var assistant: AIAssistant
    @State private var draft = ""
    @State private var showSettings = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Label(AISettings.load().model, systemImage: "cpu").smallText()
                Spacer()
                Button("Model settings…") { showSettings = true }.buttonStyle(Quiet())
            }
            if assistant.turns.isEmpty {
                EmptyCard(
                    image: "sparkles", title: "Ask about your network",
                    hint:
                        "Describe a change (\"block the guest network from reaching the internet\") or ask a question. The model proposes; nothing is sent to the console until you press Apply."
                )
            }
            ForEach(assistant.turns) { turn in
                UniFiAssistantTurn(turn: turn, store: store, assistant: assistant)
            }
            HStack(spacing: 8) {
                TextField("Ask about your network, or describe a change…", text: $draft)
                    .inputStyle()
                    .onSubmit { send() }
                Button("Send") { send() }
                    .buttonStyle(Primary())
                    .disabled(draft.trimmingCharacters(in: .whitespaces).isEmpty || assistant.sending)
            }
            .padding(.top, 4)
            if assistant.sending {
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small)
                    Text("Thinking…").smallText()
                }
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
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Spacer()
                Text(turn.prompt)
                    .font(.ui(13)).foregroundStyle(Color.ink)
                    .padding(.horizontal, 12).padding(.vertical, 8)
                    .background(Brand.teal.opacity(0.16), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            HStack(alignment: .top, spacing: 10) {
                IconBox(name: "sparkles", tint: .accent, size: 30)
                VStack(alignment: .leading, spacing: 8) {
                    if !turn.reply.isEmpty {
                        Text(turn.reply).font(.ui(13)).foregroundStyle(Color.ink)
                    }
                    if let error = turn.error { Text(error).font(.ui(12)).foregroundStyle(Color.coral) }
                    if let action = turn.action, !turn.applied, !turn.dismissed {
                        proposal(action)
                    }
                    if turn.applied {
                        Badge(title: "Applied", tone: .lime, icon: "checkmark")
                    }
                }
                Spacer(minLength: 0)
            }
        }
    }

    @ViewBuilder private func proposal(_ action: AIAction) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title(action)).titleFont(13)
            Text(detail(action)).smallText()
            HStack(spacing: 8) {
                Button("Apply") { Task { await assistant.apply(turn.id, store: store) } }
                    .buttonStyle(Primary())
                    .disabled(store.writing)
                Button("Dismiss") { assistant.dismiss(turn.id) }.buttonStyle(Quiet())
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Brand.slate.opacity(0.45)))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Brand.teal.opacity(0.25))
        )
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
            Text("Model").font(Brand.display(20, .bold)).foregroundStyle(Color.ink)
            Text(
                "Any OpenAI-compatible endpoint: Ollama on this Mac (http://127.0.0.1:11434), another machine on your network, or a cloud API (key required)."
            )
            .smallText()
            VStack(alignment: .leading, spacing: 10) {
                UniFiField(label: "Endpoint") { TextField("http://127.0.0.1:11434", text: $endpoint) }
                UniFiField(label: "Model") { TextField("qwen3:4b", text: $model) }
                UniFiField(label: "API key") { SecureField("not needed for local models", text: $key) }
            }
            .panel()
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
        .padding(22)
        .background(Color.page)
        .frame(width: 560)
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
