import SwiftUI

struct NodeCard: View {
    let node: Node
    let status: NodeStatus?

    private var online: Bool { status?.isOnline ?? false }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                OnlineDot(online: online)
                if let region = node.region, !region.isEmpty {
                    Text(verbatim: region)
                }
                Text(verbatim: node.displayName).font(.headline).lineLimit(1)
                Spacer(minLength: 4)
                if let days = node.daysLeft, days <= 30 {
                    ExpiryBadge(daysLeft: days)
                }
            }
            if online, let status {
                HStack(spacing: 10) {
                    UsageBar(label: "CPU", fraction: status.cpuFraction, detail: Format.percent(status.cpu))
                    UsageBar(label: "内存", fraction: status.ramFraction)
                    UsageBar(label: "磁盘", fraction: status.diskFraction)
                }
                HStack(spacing: 12) {
                    Label(Format.speed(status.net_out), systemImage: "arrow.up").foregroundStyle(.orange)
                    Label(Format.speed(status.net_in), systemImage: "arrow.down").foregroundStyle(.blue)
                    Spacer()
                    if let limit = node.traffic_limit, limit > 0 {
                        let used = status.trafficUsed(type: node.traffic_limit_type)
                        Text(verbatim: "\(Format.bytes(used, digits: 0))/\(Format.bytes(Double(limit), digits: 0))")
                            .foregroundStyle(Double(limit) > 0 && used / Double(limit) > 0.9 ? Color.red : Color.secondary)
                    }
                    Label(Format.uptime(status.uptime), systemImage: "clock").foregroundStyle(.secondary)
                }
                .font(.caption2.monospacedDigit())
                .labelStyle(CompactLabelStyle())
            } else {
                HStack {
                    Text("离线").font(.caption).foregroundStyle(.red)
                    if let os = node.os, !os.isEmpty {
                        Text(verbatim: os).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                    }
                }
            }
        }
        .padding(.vertical, 4)
        .opacity(online ? 1 : 0.7)
    }
}

struct CompactLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 2) {
            configuration.icon
            configuration.title
        }
    }
}
