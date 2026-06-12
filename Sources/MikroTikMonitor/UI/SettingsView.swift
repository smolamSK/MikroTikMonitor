import SwiftUI

struct SettingsView: View {
    @Bindable var settings: SettingsStore
    var poller: StatsPoller

    @State private var testResult: TestResult?
    @State private var testing = false

    enum TestResult {
        case success(String)
        case failure(String)
    }

    var body: some View {
        Form {
            Section("Router") {
                TextField("Address", text: $settings.host, prompt: Text("192.168.88.1"))
                TextField("Port", value: $settings.port, format: .number.grouping(.never))
                Toggle("Use HTTPS", isOn: $settings.useHTTPS)
                    .onChange(of: settings.useHTTPS) { _, https in
                        if settings.port == 80 || settings.port == 443 {
                            settings.port = https ? 443 : 80
                        }
                    }
                Toggle("Accept self-signed certificate", isOn: $settings.allowSelfSigned)
                    .disabled(!settings.useHTTPS)
            }

            Section("Login") {
                TextField("Username", text: $settings.username)
                SecureField("Password", text: $settings.password)
            }

            Section("Menu bar") {
                Picker("Interface", selection: $settings.menuBarInterface) {
                    Text("Automatic (busiest)").tag("")
                    ForEach(poller.interfaces) { iface in
                        Text(iface.name).tag(iface.name)
                    }
                }
            }

            Section {
                HStack {
                    Button("Test Connection") { testConnection() }
                        .disabled(testing || settings.host.isEmpty)
                    if testing { ProgressView().controlSize(.small) }
                    Spacer()
                    Button("Apply") { poller.start() }
                        .keyboardShortcut(.defaultAction)
                }
                switch testResult {
                case .success(let msg):
                    Label(msg, systemImage: "checkmark.circle.fill").foregroundStyle(.green)
                case .failure(let msg):
                    Label(msg, systemImage: "xmark.circle.fill").foregroundStyle(.red)
                case nil:
                    EmptyView()
                }
            } footer: {
                Text("Requires the REST API: enable the “www-ssl” (or “www”) service in WinBox under IP → Services. RouterOS 7.1+.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .frame(width: 420)
        .fixedSize(horizontal: false, vertical: true)
        .onDisappear { poller.start() }
    }

    private func testConnection() {
        testing = true
        testResult = nil
        let client = RouterClient(config: settings.clientConfig)
        Task {
            defer { testing = false }
            do {
                let res = try await client.systemResource()
                testResult = .success("Connected: \(res.boardName), RouterOS \(res.version)")
            } catch {
                testResult = .failure(error.localizedDescription)
            }
        }
    }
}
