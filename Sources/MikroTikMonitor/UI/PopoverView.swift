import SwiftUI

struct PopoverView: View {
    var poller: StatsPoller
    @Environment(\.openWindow) private var openWindow
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            header

            switch poller.state {
            case .failed(let message):
                Label(message, systemImage: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange)
                    .font(.callout)
            case .idle:
                Text("Open Settings to configure your router connection.")
                    .foregroundStyle(.secondary)
                    .font(.callout)
            case .connecting:
                HStack(spacing: 6) {
                    ProgressView().controlSize(.small)
                    Text("Connecting…").foregroundStyle(.secondary)
                }
            case .connected:
                systemRow
                Divider()
                interfaceList
            }

            Divider()

            HStack {
                Button("Dashboard") {
                    openWindow(id: "dashboard")
                    NSApp.activate(ignoringOtherApps: true)
                }
                Button("Settings…") {
                    openSettings()
                    NSApp.activate(ignoringOtherApps: true)
                }
                Spacer()
                Button("Quit") { NSApp.terminate(nil) }
            }
            .controlSize(.small)
        }
        .padding(12)
        .frame(width: 300)
    }

    private var header: some View {
        HStack {
            Image(systemName: "wifi.router")
            Text(poller.resource?.boardName ?? "MikroTik")
                .font(.headline)
            Spacer()
            Circle()
                .fill(poller.state == .connected ? Color.green : Color.red)
                .frame(width: 8, height: 8)
        }
    }

    private var systemRow: some View {
        HStack(spacing: 14) {
            if let res = poller.resource {
                StatBadge(icon: "cpu", value: "\(res.cpuLoad)%")
                StatBadge(
                    icon: "memorychip",
                    value: Format.bytes(res.totalMemory - res.freeMemory)
                )
                if let temp = poller.health.first(where: { $0.name.contains("temperature") }) {
                    StatBadge(icon: "thermometer.medium", value: "\(temp.value)°")
                }
                Spacer()
            }
        }
        .font(.callout)
    }

    private var interfaceList: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(poller.interfaces.filter(\.running)) { iface in
                HStack {
                    Text(iface.name)
                        .lineLimit(1)
                    Spacer()
                    Text("↓\(Format.bps(iface.rxBps))  ↑\(Format.bps(iface.txBps))")
                        .font(.system(.callout, design: .monospaced))
                        .foregroundStyle(.secondary)
                }
                .font(.callout)
            }
        }
    }
}

struct StatBadge: View {
    let icon: String
    let value: String

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon).foregroundStyle(.secondary)
            Text(value).monospacedDigit()
        }
    }
}
