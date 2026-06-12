import Foundation
import Observation

struct TrafficSample: Identifiable {
    let date: Date
    let rxBps: Double // bits per second
    let txBps: Double

    var id: Date { date }
}

struct InterfaceStats: Identifiable {
    let name: String
    let type: String
    let running: Bool
    let comment: String?
    var rxBps: Double = 0
    var txBps: Double = 0

    var id: String { name }
}

enum ConnectionState: Equatable {
    case idle          // not configured yet
    case connecting
    case connected
    case failed(String)
}

@MainActor
@Observable
final class StatsPoller {
    private(set) var state: ConnectionState = .idle
    private(set) var resource: SystemResource?
    private(set) var health: [HealthItem] = []
    private(set) var interfaces: [InterfaceStats] = []
    private(set) var history: [String: [TrafficSample]] = [:]

    private let settings: SettingsStore
    private var pollTask: Task<Void, Never>?
    private var lastCounters: [String: (rx: Int64, tx: Int64, at: Date)] = [:]

    private static let interval: Duration = .seconds(1)
    private static let slowEvery = 3 // resource/health every Nth tick
    private static let historyLength = 180

    init(settings: SettingsStore) {
        self.settings = settings
    }

    func start() {
        pollTask?.cancel()
        lastCounters = [:]
        history = [:]
        interfaces = []
        resource = nil
        health = []

        guard settings.clientConfig.isConfigured else {
            state = .idle
            return
        }
        state = .connecting

        let client = RouterClient(config: settings.clientConfig)
        pollTask = Task { [weak self] in
            var tick = 0
            var failureStreak = 0
            while !Task.isCancelled {
                guard let self else { return }
                do {
                    try await self.poll(client: client, includeSlow: tick % Self.slowEvery == 0)
                    self.state = .connected
                    failureStreak = 0
                    tick += 1
                    try? await Task.sleep(for: Self.interval)
                } catch is CancellationError {
                    return
                } catch {
                    self.state = .failed(error.localizedDescription)
                    self.lastCounters = [:]
                    failureStreak += 1
                    let backoff = min(30, 2 << min(failureStreak, 4)) // 4,8,16,32→30s cap
                    try? await Task.sleep(for: .seconds(backoff))
                }
            }
        }
    }

    func stop() {
        pollTask?.cancel()
        pollTask = nil
    }

    private func poll(client: RouterClient, includeSlow: Bool) async throws {
        let ifaces = try await client.interfaces()
        let now = Date()
        apply(interfaces: ifaces, at: now)

        if includeSlow {
            resource = try await client.systemResource()
            // Some boards (e.g. CHR) have no health sensors; don't fail the poll.
            health = (try? await client.systemHealth()) ?? []
        }
    }

    private func apply(interfaces ifaces: [RouterInterface], at now: Date) {
        var stats: [InterfaceStats] = []
        for iface in ifaces where !iface.disabled {
            var s = InterfaceStats(
                name: iface.name, type: iface.type,
                running: iface.running, comment: iface.comment
            )
            if let prev = lastCounters[iface.name] {
                let dt = now.timeIntervalSince(prev.at)
                let drx = iface.rxByte - prev.rx
                let dtx = iface.txByte - prev.tx
                // Skip samples on counter reset or degenerate intervals.
                if dt > 0.2, drx >= 0, dtx >= 0 {
                    s.rxBps = Double(drx) * 8 / dt
                    s.txBps = Double(dtx) * 8 / dt
                    var samples = history[iface.name] ?? []
                    samples.append(TrafficSample(date: now, rxBps: s.rxBps, txBps: s.txBps))
                    if samples.count > Self.historyLength {
                        samples.removeFirst(samples.count - Self.historyLength)
                    }
                    history[iface.name] = samples
                }
            }
            lastCounters[iface.name] = (iface.rxByte, iface.txByte, now)
            stats.append(s)
        }
        self.interfaces = stats.sorted { ($0.running ? 0 : 1, $0.name) < ($1.running ? 0 : 1, $1.name) }
    }

    /// Interface shown in the menu bar: the configured one, or the busiest running one.
    var menuBarStats: InterfaceStats? {
        if !settings.menuBarInterface.isEmpty,
           let chosen = interfaces.first(where: { $0.name == settings.menuBarInterface }) {
            return chosen
        }
        return interfaces.filter(\.running).max { $0.rxBps + $0.txBps < $1.rxBps + $1.txBps }
    }
}

enum Format {
    /// 12_345_678 → "12.3M" (bits per second, SI units)
    static func bps(_ value: Double) -> String {
        switch value {
        case ..<1_000: return String(format: "%.0f", value)
        case ..<1_000_000: return String(format: "%.1fk", value / 1_000)
        case ..<1_000_000_000: return String(format: "%.1fM", value / 1_000_000)
        default: return String(format: "%.2fG", value / 1_000_000_000)
        }
    }

    static func bytes(_ value: Int64) -> String {
        ByteCountFormatter.string(fromByteCount: value, countStyle: .memory)
    }
}
