import Foundation
import Observation

@Observable
final class SettingsStore {
    var host: String { didSet { defaults.set(host, forKey: "host") } }
    var port: Int { didSet { defaults.set(port, forKey: "port") } }
    var useHTTPS: Bool { didSet { defaults.set(useHTTPS, forKey: "useHTTPS") } }
    var allowSelfSigned: Bool { didSet { defaults.set(allowSelfSigned, forKey: "allowSelfSigned") } }
    var username: String { didSet { defaults.set(username, forKey: "username") } }
    /// Interface name shown in the menu bar; empty = auto (busiest running interface).
    var menuBarInterface: String { didSet { defaults.set(menuBarInterface, forKey: "menuBarInterface") } }
    var password: String { didSet { PasswordStore.savePassword(password) } }

    private let defaults = UserDefaults.standard

    init() {
        host = defaults.string(forKey: "host") ?? ""
        let storedPort = defaults.integer(forKey: "port")
        let storedHTTPS = defaults.object(forKey: "useHTTPS") as? Bool ?? true
        port = storedPort != 0 ? storedPort : (storedHTTPS ? 443 : 80)
        useHTTPS = storedHTTPS
        allowSelfSigned = defaults.object(forKey: "allowSelfSigned") as? Bool ?? true
        // RouterOS's default user; an empty username can never log in anyway.
        let storedUser = defaults.string(forKey: "username") ?? ""
        username = storedUser.isEmpty ? "admin" : storedUser
        menuBarInterface = defaults.string(forKey: "menuBarInterface") ?? ""
        password = PasswordStore.loadPassword()
    }

    var clientConfig: RouterClient.Config {
        .init(
            host: host,
            port: port,
            useHTTPS: useHTTPS,
            allowSelfSigned: allowSelfSigned,
            username: username,
            password: password
        )
    }
}
