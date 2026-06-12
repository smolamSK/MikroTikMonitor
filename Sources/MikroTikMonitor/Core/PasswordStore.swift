import Foundation

/// Stores the router password in a user-only-readable file under
/// ~/Library/Application Support. Chosen over the Keychain because ad-hoc
/// code signatures change on every rebuild, which invalidates Keychain ACLs
/// and triggers a consent dialog on each launch.
enum PasswordStore {
    private static var fileURL: URL {
        let dir = FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("MikroTik Monitor", isDirectory: true)
        try? FileManager.default.createDirectory(
            at: dir,
            withIntermediateDirectories: true,
            attributes: [.posixPermissions: 0o700]
        )
        return dir.appendingPathComponent("password")
    }

    static func savePassword(_ password: String) {
        if password.isEmpty {
            try? FileManager.default.removeItem(at: fileURL)
            return
        }
        try? Data(password.utf8).write(to: fileURL, options: .atomic)
        try? FileManager.default.setAttributes(
            [.posixPermissions: 0o600], ofItemAtPath: fileURL.path
        )
    }

    static func loadPassword() -> String {
        (try? String(contentsOf: fileURL, encoding: .utf8)) ?? ""
    }
}
