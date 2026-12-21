import Foundation

/// public:queryMetrics
struct QueryMetricsResponse: Decodable, Sendable {
    var start: String?
    var end: String?
    var series: [MetricSeries]?
}

struct MetricSeries: Decodable, Hashable, Sendable, Identifiable {
    var metric_key: String
    var entity_id: String?
    var unit: String?
    var tags: [String: String]?
    var points: [MetricPoint]?

    var id: String {
        let tagText = (tags ?? [:]).sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }.joined(separator: ",")
        return metric_key + "|" + tagText
    }

    var taskID: String? { tags?["task_id"] }
}

/// 主控 1.7 起的线上格式为 points_v1：[unix_ms, value|null, count, labels?]；旧格式是 {time, value}。
struct MetricPoint: Decodable, Hashable, Sendable {
    var date: Date
    var value: Double?

    init(date: Date, value: Double?) {
        self.date = date
        self.value = value
    }

    private enum CodingKeys: String, CodingKey { case time, value }

    init(from decoder: Decoder) throws {
        if var array = try? decoder.unkeyedContainer() {
            let millis = try array.decode(Double.self)
            date = Date(timeIntervalSince1970: millis / 1000)
            value = array.isAtEnd ? nil : try array.decodeIfPresent(Double.self)
            return
        }
        let object = try decoder.container(keyedBy: CodingKeys.self)
        let text = try object.decode(String.self, forKey: .time)
        guard let parsed = KomariDate.parse(text) else {
            throw DecodingError.dataCorruptedError(forKey: .time, in: object, debugDescription: "bad time \(text)")
        }
        date = parsed
        value = try object.decodeIfPresent(Double.self, forKey: .value)
    }
}

/// public:getPingMetricStats
struct PingMetricStatsResponse: Codable, Sendable {
    var stats: [PingMetricStat]?
}

struct PingMetricStat: Codable, Hashable, Sendable {
    var entity_id: String?
    var task_id: String?
    var name: String?
    var type: String?
    var total: Int?
    var valid: Int?
    var loss: Double?
    var min: Double?
    var max: Double?
    var avg: Double?
    var latest: Double?
    var p50: Double?
    var p99: Double?
}

/// public:getPublicPingTasks
struct PublicPingTask: Codable, Hashable, Sendable, Identifiable {
    var id: Int
    var name: String
    var type: String?
    var interval: Int?
    var clients: [String]?
}

/// 历史图表的时间范围
enum MetricRange: Int, CaseIterable, Identifiable, Sendable {
    case hour1 = 1
    case hour6 = 6
    case day1 = 24
    case day7 = 168
    case day30 = 720

    var id: Int { rawValue }
    var hours: Int { rawValue }

    var title: String {
        switch self {
        case .hour1: return String(localized: "1 小时")
        case .hour6: return String(localized: "6 小时")
        case .day1: return String(localized: "24 小时")
        case .day7: return String(localized: "7 天")
        case .day30: return String(localized: "30 天")
        }
    }
}

extension KomariClient {
    /// 查询节点的历史指标（metric key 如 cpu.usage、memory.used、net.in.rate、load.average、ping.latency_ms）。
    func queryMetrics(uuid: String, keys: [String], hours: Int, maxPoints: Int = 240) async throws -> [MetricSeries] {
        let response: QueryMetricsResponse = try await call("public:queryMetrics", [
            "metric_keys": keys,
            "entity_id": uuid,
            "hours": hours,
            "max_points": maxPoints,
            "aggregation": "avg",
            "fill_empty": true,
        ], timeout: 30)
        return response.series ?? []
    }

    func nodes() async throws -> [Node] {
        let map: [String: Node] = try await call("common:getNodes")
        return map.values.sorted { lhs, rhs in
            (lhs.weight ?? 0, lhs.displayName) < (rhs.weight ?? 0, rhs.displayName)
        }
    }

    func latestStatus() async throws -> [String: NodeStatus] {
        try await call("common:getNodesLatestStatus")
    }
}
