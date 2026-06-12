import SwiftUI

struct MenuBarLabel: View {
    var poller: StatsPoller

    var body: some View {
        switch poller.state {
        case .connected:
            let s = poller.menuBarStats
            Text("↓\(Format.bps(s?.rxBps ?? 0)) ↑\(Format.bps(s?.txBps ?? 0))")
                .font(.system(.body, design: .monospaced).weight(.regular))
                .monospacedDigit()
        case .connecting:
            Text("↓— ↑—")
                .font(.system(.body, design: .monospaced))
        case .failed:
            Image(systemName: "wifi.router")
                .symbolVariant(.slash)
        case .idle:
            Image(systemName: "wifi.router")
        }
    }
}
