import Foundation

enum RouterClientError: LocalizedError {
    case notConfigured
    case badURL
    case unauthorized
    case httpError(Int, String)
    case network(Error)

    var errorDescription: String? {
        switch self {
        case .notConfigured: return "Router address or username is missing — fill in both in Settings."
        case .badURL: return "Invalid router address."
        case .unauthorized: return "Login failed — check username and password."
        case .httpError(let code, let body):
            let detail = body.isEmpty ? "" : " — \(body)"
            return "Router returned HTTP \(code)\(detail)"
        case .network(let err): return err.localizedDescription
        }
    }
}

final class RouterClient: NSObject, URLSessionDelegate {
    struct Config: Equatable {
        var host: String
        var port: Int
        var useHTTPS: Bool
        var allowSelfSigned: Bool
        var username: String
        var password: String

        var isConfigured: Bool { !host.isEmpty && !username.isEmpty }
    }

    private let config: Config
    private lazy var session: URLSession = {
        let cfg = URLSessionConfiguration.ephemeral
        cfg.timeoutIntervalForRequest = 5
        cfg.httpCookieAcceptPolicy = .never
        // The router sends no cache headers; without this, URLSession serves
        // stale counter values from its cache and all rates read as zero.
        cfg.requestCachePolicy = .reloadIgnoringLocalCacheData
        cfg.urlCache = nil
        return URLSession(configuration: cfg, delegate: self, delegateQueue: nil)
    }()

    init(config: Config) {
        self.config = config
    }

    func get<T: Decodable>(_ path: String) async throws -> T {
        guard config.isConfigured else { throw RouterClientError.notConfigured }

        var comps = URLComponents()
        comps.scheme = config.useHTTPS ? "https" : "http"
        comps.host = config.host
        comps.port = config.port
        comps.path = "/rest/" + path
        guard let url = comps.url else { throw RouterClientError.badURL }

        var request = URLRequest(url: url)
        let credentials = Data("\(config.username):\(config.password)".utf8).base64EncodedString()
        request.setValue("Basic \(credentials)", forHTTPHeaderField: "Authorization")

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw RouterClientError.network(error)
        }

        let http = response as! HTTPURLResponse
        switch http.statusCode {
        case 200:
            return try JSONDecoder().decode(T.self, from: data)
        case 401, 403:
            throw RouterClientError.unauthorized
        default:
            let body = String(data: data.prefix(200), encoding: .utf8) ?? ""
            throw RouterClientError.httpError(http.statusCode, body)
        }
    }

    func systemResource() async throws -> SystemResource { try await get("system/resource") }
    func systemHealth() async throws -> [HealthItem] { try await get("system/health") }
    func interfaces() async throws -> [RouterInterface] { try await get("interface") }

    // Accept the router's self-signed certificate only when the user opted in,
    // and only for the configured host.
    func urlSession(
        _ session: URLSession,
        didReceive challenge: URLAuthenticationChallenge,
        completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void
    ) {
        guard challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust,
              config.allowSelfSigned,
              challenge.protectionSpace.host == config.host,
              let trust = challenge.protectionSpace.serverTrust
        else {
            completionHandler(.performDefaultHandling, nil)
            return
        }
        completionHandler(.useCredential, URLCredential(trust: trust))
    }
}
