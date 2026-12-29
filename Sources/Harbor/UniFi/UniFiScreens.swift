import SwiftUI

/// Root of the read-only uSentry UI: a picker over the five UniFi screens.
struct UniFiRootView: View {
    @State private var store: UniFiStore
    @Binding var tab: UniFiStore.Tab

    init(store: UniFiStore, tab: Binding<UniFiStore.Tab>) {
        _store = State(initialValue: store)
        _tab = tab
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
                    if let error = store.error {
                        Label(error, systemImage: "exclamationmark.triangle.fill")
                            .smallText()
                            .foregroundStyle(Color.amber)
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

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(store.devices) { device in
                UniFiRow(
                    title: device.name,
                    subtitle: [device.model, device.ipAddress, device.firmwareVersion].compactMap { $0 }.joined(separator: " · "),
                    badge: device.state,
                    badgeTint: device.state == "ONLINE" ? .lime : .dim)
            }
        }
    }
}

// MARK: - Clients

struct UniFiClientsScreen: View {
    var store: UniFiStore

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(store.clients) { client in
                UniFiRow(
                    title: client.name ?? client.macAddress ?? client.id,
                    subtitle: [client.type, client.ipAddress, client.macAddress].compactMap { $0 }.joined(separator: " · "))
            }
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
                    subtitle: ["VLAN \(network.vlanId.map(String.init) ?? "—")", network.management, network.isDefault == true ? "default" : nil]
                        .compactMap { $0 }.joined(separator: " · "),
                    badge: network.enabled == false ? "disabled" : nil)
            }
            Text("Wi-Fi").titleFont(15).padding(.top, 8)
            ForEach(store.wifi) { broadcast in
                UniFiRow(
                    title: broadcast.name,
                    subtitle: [broadcast.type, broadcast.securityConfiguration?.type,
                        broadcast.broadcastingFrequenciesGHz.map { $0.map { "\($0) GHz" }.joined(separator: ", ") }]
                        .compactMap { $0 }.joined(separator: " · "),
                    badge: broadcast.enabled == false ? "disabled" : nil)
            }
        }
    }
}

// MARK: - Firewall

struct UniFiFirewallScreen: View {
    var store: UniFiStore

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Policies").titleFont(15)
            ForEach(store.policiesByIndex) { policy in
                UniFiRow(
                    title: policy.name,
                    subtitle: ["Rule \(policy.index)", policy.action.type ?? "—"]
                        .compactMap { $0 }.joined(separator: " · "),
                    badge: policy.enabled ? "enabled" : "disabled",
                    badgeTint: policy.enabled ? .lime : .dim)
            }
            Text("Zones").titleFont(15).padding(.top, 8)
            ForEach(store.zones) { zone in
                UniFiRow(title: zone.name, subtitle: zone.networkIds.count == 1 ? "1 network" : "\(zone.networkIds.count) networks")
            }
        }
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
