import Foundation

/// 数值显示：容量、速率、百分比、运行时长。
enum Format {
    static func bytes(_ value: Double?, digits: Int = 1) -> String {
        guard let value, value.isFinite else { return "–" }
        let units = ["B", "KB", "MB", "GB", "TB", "PB"]
        var size = abs(value)
        var index = 0
        while size >= 1024, index < units.count - 1 {
            size /= 1024
            index += 1
        }
        let sign = value < 0 ? "-" : ""
        if index == 0 { return "\(sign)\(Int(size)) B" }
        return sign + String(format: "%.\(digits)f %@", size, units[index])
    }

    static func bytes(_ value: Int64?) -> String { bytes(value.map(Double.init)) }

    static func speed(_ value: Double?) -> String {
        guard value != nil else { return "–" }
        return bytes(value) + "/s"
    }

    /// value 为 0...100 的百分数
    static func percent(_ value: Double?, digits: Int = 1) -> String {
        guard let value, value.isFinite else { return "–" }
        return String(format: "%.\(digits)f%%", value)
    }

    /// value 为 0...1 的比例
    static func ratio(_ value: Double?, digits: Int = 0) -> String {
        guard let value, value.isFinite else { return "–" }
        return String(format: "%.\(digits)f%%", value * 100)
    }

    static func fraction(_ used: Double?, _ total: Double?) -> Double {
        guard let used, let total, total > 0 else { return 0 }
        return min(max(used / total, 0), 1)
    }

    static func number(_ value: Double?, digits: Int = 2) -> String {
        guard let value, value.isFinite else { return "–" }
        return String(format: "%.\(digits)f", value)
    }

    static func uptime(_ seconds: Double?) -> String {
        guard let seconds, seconds > 0 else { return "–" }
        let formatter = DateComponentsFormatter()
        formatter.allowedUnits = seconds >= 86_400 ? [.day, .hour] : [.hour, .minute]
        formatter.unitsStyle = .abbreviated
        formatter.maximumUnitCount = 2
        return formatter.string(from: seconds) ?? "–"
    }

    static func latency(_ ms: Double?) -> String {
        guard let ms, ms.isFinite, ms > 0 else { return "–" }
        return ms >= 100 ? String(format: "%.0f ms", ms) : String(format: "%.1f ms", ms)
    }

    static func dateTime(_ date: Date?) -> String {
        guard let date else { return "–" }
        return date.formatted(date: .abbreviated, time: .shortened)
    }

    static func relative(_ date: Date?) -> String {
        guard let date else { return "–" }
        return date.formatted(.relative(presentation: .named))
    }
}
