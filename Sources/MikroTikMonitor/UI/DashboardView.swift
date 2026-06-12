import SwiftUI

struct DashboardView: View {
    var poller: StatsPoller
    @State private var selectedInterface: String = ""

    private var currentInterface: InterfaceStats? {
        poller.interfaces.first { $0.name == selectedInterface } ?? poller.menuBarStats
    }

    var body: some View {
        Group {
            switch poller.state {
            case .idle:
                ContentUnavailableView(
                    "Not Configured",
                    systemImage: "wifi.router",
                    description: Text("Open Settings (⌘,) and enter your router's address and login.")
                )
            case .failed(let message):
                ContentUnavailableView(
                    "Connection Failed",
                    systemImage: "wifi.router.fill",
                    description: Text(message)
                )
            case .connecting:
                ProgressView("Connecting…")
            case .connected:
                content
            }
        }
        .frame(minWidth: 640, minHeight: 480)
        .navigationTitle(poller.resource.map { "\($0.boardName) — RouterOS \($0.version)" } ?? "MikroTik Monitor")
    }

    private var content: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                healthCards

                GroupBox {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Picker("Interface", selection: $selectedInterface) {
                                ForEach(poller.interfaces) { iface in
                                    Text(iface.name + (iface.running ? "" : " (down)"))
                                        .tag(iface.name)
                                }
                            }
                            .frame(maxWidth: 260)
                            Spacer()
                            if let s = currentInterface {
                                Text("↓ \(Format.bps(s.rxBps))bps   ↑ \(Format.bps(s.txBps))bps")
                                    .font(.system(.title3, design: .monospaced))
                                    .monospacedDigit()
                            }
                        }
                        TrafficChartView(
                            samples: currentInterface.flatMap { poller.history[$0.name] } ?? []
                        )
                        .frame(height: 240)
                    }
                    .padding(8)
                } label: {
                    Label("Traffic", systemImage: "chart.xyaxis.line")
                }

                interfaceTable
            }
            .padding()
        }
        .onAppear {
            if selectedInterface.isEmpty {
                selectedInterface = poller.menuBarStats?.name ?? poller.interfaces.first?.name ?? ""
            }
        }
    }

    private var healthCards: some View {
        HStack(spacing: 12) {
            if let res = poller.resource {
                HealthCard(title: "CPU", value: "\(res.cpuLoad)%", icon: "cpu") {
                    ProgressView(value: Double(res.cpuLoad), total: 100)
                }
                let used = res.totalMemory - res.freeMemory
                HealthCard(
                    title: "Memory",
                    value: "\(Format.bytes(used)) / \(Format.bytes(res.totalMemory))",
                    icon: "memorychip"
                ) {
                    ProgressView(value: Double(used), total: Double(res.totalMemory))
                }
                HealthCard(title: "Uptime", value: res.uptime, icon: "clock") { EmptyView() }
                ForEach(poller.health) { item in
                    HealthCard(
                        title: item.name.replacingOccurrences(of: "-", with: " ").capitalized,
                        value: item.value + (item.type == "C" ? " °C" : item.type.map { " \($0)" } ?? ""),
                        icon: item.name.contains("temp") ? "thermometer.medium" : "bolt"
                    ) { EmptyView() }
                }
            }
        }
    }

    private var interfaceTable: some View {
        GroupBox {
            Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 6) {
                GridRow {
                    Text("Interface").bold()
                    Text("Type").bold()
                    Text("Status").bold()
                    Text("Download").bold().gridColumnAlignment(.trailing)
                    Text("Upload").bold().gridColumnAlignment(.trailing)
                }
                Divider()
                ForEach(poller.interfaces) { iface in
                    GridRow {
                        Text(iface.name)
                        Text(iface.type).foregroundStyle(.secondary)
                        Text(iface.running ? "up" : "down")
                            .foregroundStyle(iface.running ? .green : .secondary)
                        Text("\(Format.bps(iface.rxBps))bps").monospacedDigit()
                        Text("\(Format.bps(iface.txBps))bps").monospacedDigit()
                    }
                }
            }
            .padding(8)
        } label: {
            Label("Interfaces", systemImage: "network")
        }
    }
}

struct HealthCard<Accessory: View>: View {
    let title: String
    let value: String
    let icon: String
    @ViewBuilder let accessory: Accessory

    var body: some View {
        GroupBox {
            VStack(alignment: .leading, spacing: 6) {
                Label(title, systemImage: icon)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.headline)
                    .monospacedDigit()
                    .lineLimit(1)
                accessory
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(4)
        }
    }
}
