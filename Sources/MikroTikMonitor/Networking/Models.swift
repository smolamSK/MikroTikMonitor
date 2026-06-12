import Foundation

/// `/rest/system/resource` — all numeric fields arrive as JSON strings.
struct SystemResource: Decodable {
    let uptime: String
    let version: String
    let boardName: String
    let cpuLoad: Int
    let freeMemory: Int64
    let totalMemory: Int64
    let cpuCount: Int?
    let architectureName: String?

    enum CodingKeys: String, CodingKey {
        case uptime, version
        case boardName = "board-name"
        case cpuLoad = "cpu-load"
        case freeMemory = "free-memory"
        case totalMemory = "total-memory"
        case cpuCount = "cpu-count"
        case architectureName = "architecture-name"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        uptime = try c.decode(String.self, forKey: .uptime)
        version = try c.decode(String.self, forKey: .version)
        boardName = try c.decode(String.self, forKey: .boardName)
        cpuLoad = try c.decodeRouterInt(forKey: .cpuLoad)
        freeMemory = try c.decodeRouterInt64(forKey: .freeMemory)
        totalMemory = try c.decodeRouterInt64(forKey: .totalMemory)
        cpuCount = try? c.decodeRouterInt(forKey: .cpuCount)
        architectureName = try? c.decode(String.self, forKey: .architectureName)
    }
}

/// One entry of `/rest/system/health` (RouterOS 7 returns an array).
struct HealthItem: Decodable, Identifiable {
    let name: String
    let value: String
    let type: String?

    var id: String { name }
}

/// One entry of `/rest/interface`.
struct RouterInterface: Decodable, Identifiable {
    let id: String
    let name: String
    let type: String
    let running: Bool
    let disabled: Bool
    let rxByte: Int64
    let txByte: Int64
    let comment: String?

    enum CodingKeys: String, CodingKey {
        case id = ".id"
        case name, type, running, disabled, comment
        case rxByte = "rx-byte"
        case txByte = "tx-byte"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        type = try c.decodeIfPresent(String.self, forKey: .type) ?? "unknown"
        running = (try? c.decodeRouterBool(forKey: .running)) ?? false
        disabled = (try? c.decodeRouterBool(forKey: .disabled)) ?? false
        rxByte = (try? c.decodeRouterInt64(forKey: .rxByte)) ?? 0
        txByte = (try? c.decodeRouterInt64(forKey: .txByte)) ?? 0
        comment = try c.decodeIfPresent(String.self, forKey: .comment)
    }
}

// RouterOS REST encodes numbers and booleans as strings ("123", "true").
extension KeyedDecodingContainer {
    func decodeRouterInt(forKey key: Key) throws -> Int {
        if let s = try? decode(String.self, forKey: key), let v = Int(s) { return v }
        return try decode(Int.self, forKey: key)
    }

    func decodeRouterInt64(forKey key: Key) throws -> Int64 {
        if let s = try? decode(String.self, forKey: key), let v = Int64(s) { return v }
        return try decode(Int64.self, forKey: key)
    }

    func decodeRouterBool(forKey key: Key) throws -> Bool {
        if let s = try? decode(String.self, forKey: key) { return s == "true" || s == "yes" }
        return try decode(Bool.self, forKey: key)
    }
}
