import Foundation

// 模型字段名与主控 JSON 键名一致（snake_case），字段尽量可选，主控增减字段时不会解码失败。

/// common:getNodes 返回的节点信息（{ uuid: Node }）。
struct Node: Codable, Identifiable, Hashable, Sendable {
    var uuid: String
    var name: String?
    var cpu_name: String?
    var virtualization: String?
    var arch: String?
    var cpu_cores: Int?
    var cpu_physical_cores: Int?
    var os: String?
    var kernel_version: String?
    var gpu_name: String?
    var region: String?
    var mem_total: Int64?
    var swap_total: Int64?
    var disk_total: Int64?
    var version: String?
    var weight: Int?
    var price: Double?
    var billing_cycle: Int?
    var auto_renewal: Bool?
    var currency: String?
    var expired_at: String?
    var created_at: String?
    var last_seen_at: String?
    var group: String?
    var tags: String?
    var public_remark: String?
    var remark: String?
    var hidden: Bool?
    var traffic_limit: Int64?
    var traffic_limit_type: String?
    var ipv4: String?
    var ipv6: String?

    var id: String { uuid }

    var displayName: String {
        if let name, !name.isEmpty { return name }
        return String(uuid.prefix(8))
    }

    var expiresAt: Date? { KomariDate.parse(expired_at) }

    /// 剩余天数；没有到期日或超过 10 年（视为长期）时为 nil。
    var daysLeft: Int? {
        guard let expiresAt else { return nil }
        let days = Int(floor(expiresAt.timeIntervalSinceNow / 86_400))
        return days > 3650 ? nil : days
    }

    var tagList: [String] {
        (tags ?? "").split(whereSeparator: { $0 == ";" || $0 == "," }).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
    }

    var isRustAgent: Bool { (version ?? "").hasPrefix("rs-") }
}

struct PingSummary: Codable, Hashable, Sendable {
    var name: String?
    var latest: Double?
    var avg: Double?
    var loss: Double?
    var min: Double?
    var max: Double?
}

/// common:getNodesLatestStatus 返回的实时状态（{ uuid: NodeStatus }）。
struct NodeStatus: Codable, Hashable, Sendable {
    var client: String?
    var time: String?
    var online: Bool?
    var cpu: Double?
    var gpu: Double?
    var ram: Double?
    var ram_total: Double?
    var swap: Double?
    var swap_total: Double?
    var load: Double?
    var load5: Double?
    var load15: Double?
    var temp: Double?
    var disk: Double?
    var disk_total: Double?
    var net_in: Double?
    var net_out: Double?
    var net_total_up: Double?
    var net_total_down: Double?
    var process: Double?
    var connections: Double?
    var connections_udp: Double?
    var traffic_cycle_mode: String?
    var uptime: Double?
    var ping: [String: PingSummary]?

    var isOnline: Bool { online ?? false }
    var cpuFraction: Double { min(max((cpu ?? 0) / 100, 0), 1) }
    var ramFraction: Double { Format.fraction(ram, ram_total) }
    var diskFraction: Double { Format.fraction(disk, disk_total) }
    var swapFraction: Double { Format.fraction(swap, swap_total) }
    var updatedAt: Date? { KomariDate.parse(time) }

    /// 按节点的流量限制类型计算已用流量（sum/max/min/up/down）。
    func trafficUsed(type: String?) -> Double {
        let up = net_total_up ?? 0
        let down = net_total_down ?? 0
        switch (type ?? "sum").lowercased() {
        case "max": return Swift.max(up, down)
        case "min": return Swift.min(up, down)
        case "up": return up
        case "down": return down
        default: return up + down
        }
    }
}

/// common:getMe
struct Me: Codable, Hashable, Sendable {
    var logged_in: Bool?
    var username: String?
    var uuid: String?
}

/// common:getVersion
struct VersionInfo: Codable, Hashable, Sendable {
    var version: String?
    var hash: String?
}
