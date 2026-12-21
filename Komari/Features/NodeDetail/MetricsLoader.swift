import Foundation
import Observation

/// 详情页的历史数据：按时间范围加载指标与延迟统计，前台每分钟刷新。
@MainActor
@Observable
final class MetricsLoader {
    let client: KomariClient
    let uuid: String
    var range: MetricRange = .hour1 {
        didSet { if oldValue != range { Task { await load() } } }
    }

    private(set) var series: [String: [MetricSeries]] = [:]
    private(set) var pingStats: [PingMetricStat] = []
    private(set) var isLoading = false
    private(set) var error: String?
    private var refreshTask: Task<Void, Never>?

    static let keys = [
        "cpu.usage", "memory.used", "swap.used", "disk.used",
        "net.in.rate", "net.out.rate", "load.average",
        "connections.tcp", "connections.udp", "process.count",
        "gpu.usage", "temperature", "ping.latency_ms",
    ]

    init(client: KomariClient, uuid: String) {
        self.client = client
        self.uuid = uuid
    }

    func start() {
        guard refreshTask == nil else { return }
        refreshTask = Task { [weak self] in
            while !Task.isCancelled {
                await self?.load()
                try? await Task.sleep(for: .seconds(60))
            }
        }
    }

    func stop() {
        refreshTask?.cancel()
        refreshTask = nil
    }

    func load() async {
        isLoading = true
        defer { isLoading = false }
        let range = self.range
        do {
            async let metrics = client.queryMetrics(uuid: uuid, keys: MetricsLoader.keys, hours: range.hours, maxPoints: 300)
            async let stats: PingMetricStatsResponse = client.call("public:getPingMetricStats", [
                "entity_id": uuid, "hours": range.hours, "max_points": 300,
            ])
            let list = try await metrics
            guard range == self.range else { return }
            series = Dictionary(grouping: list, by: \.metric_key)
            pingStats = ((try? await stats)?.stats ?? []).sorted { ($0.name ?? "") < ($1.name ?? "") }
            error = nil
        } catch is CancellationError {
        } catch {
            self.error = error.localizedDescription
        }
    }

    func points(_ key: String) -> [MetricPoint] {
        (series[key]?.first?.points ?? []).filter { $0.value != nil }
    }

    var pingSeries: [MetricSeries] { series["ping.latency_ms"] ?? [] }

    func pingName(_ taskID: String?) -> String {
        guard let taskID else { return "?" }
        return pingStats.first { $0.task_id == taskID }?.name ?? "#\(taskID)"
    }

    func hasData(_ key: String) -> Bool {
        points(key).contains { ($0.value ?? 0) != 0 }
    }
}
