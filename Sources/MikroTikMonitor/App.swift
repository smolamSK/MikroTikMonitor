import SwiftUI

@main
struct MikroTikMonitorApp: App {
    @State private var settings: SettingsStore
    @State private var poller: StatsPoller

    init() {
        let settings = SettingsStore()
        let poller = StatsPoller(settings: settings)
        _settings = State(initialValue: settings)
        _poller = State(initialValue: poller)
        poller.start()
    }

    var body: some Scene {
        MenuBarExtra {
            PopoverView(poller: poller)
        } label: {
            MenuBarLabel(poller: poller)
        }
        .menuBarExtraStyle(.window)

        Window("MikroTik Monitor", id: "dashboard") {
            DashboardView(poller: poller)
        }
        .defaultSize(width: 760, height: 600)

        Settings {
            SettingsView(settings: settings, poller: poller)
        }
    }
}
