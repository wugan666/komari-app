import SwiftUI
import WidgetKit

struct KomariWidgetView: View {
    let entry: KomariEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch family {
        case .systemSmall: small
        case .systemLarge: list(limit: 8)
        default: list(limit: 3)
        }
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(verbatim: entry.instanceName).font(.caption.weight(.semibold)).lineLimit(1)
            if let error = entry.error {
                Spacer()
                Text(verbatim: error).font(.caption2).foregroundStyle(.secondary).lineLimit(3)
                Spacer()
            } else {
                Spacer(minLength: 0)
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text(verbatim: "\(entry.online)").font(.system(size: 34, weight: .bold, design: .rounded))
                    Text(verbatim: "/\(entry.total)").font(.headline).foregroundStyle(.secondary)
                }
                Text("在线").font(.caption2).foregroundStyle(.secondary)
                Spacer(minLength: 0)
                Label(Format.speed(entry.upload), systemImage: "arrow.up").foregroundStyle(.orange)
                Label(Format.speed(entry.download), systemImage: "arrow.down").foregroundStyle(.blue)
            }
        }
        .font(.caption2.monospacedDigit())
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private func list(limit: Int) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(verbatim: entry.instanceName).font(.subheadline.weight(.semibold)).lineLimit(1)
                Spacer()
                Text(verbatim: "\(entry.online)/\(entry.total)").font(.caption.monospacedDigit()).foregroundStyle(.green)
                Label(Format.speed(entry.upload), systemImage: "arrow.up").foregroundStyle(.orange)
                Label(Format.speed(entry.download), systemImage: "arrow.down").foregroundStyle(.blue)
            }
            .font(.caption2.monospacedDigit())
            if let error = entry.error {
                Spacer()
                Text(verbatim: error).font(.caption).foregroundStyle(.secondary)
                Spacer()
            } else {
                ForEach(entry.rows.prefix(limit)) { row in
                    Link(destination: URL(string: "komari://node/\(row.id)")!) {
                        WidgetRowView(row: row)
                    }
                }
                Spacer(minLength: 0)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

private struct WidgetRowView: View {
    let row: WidgetNodeRow

    var body: some View {
        HStack(spacing: 6) {
            Circle().fill(row.online ? Color.green : Color.red).frame(width: 6, height: 6)
            Text(verbatim: "\(row.region) \(row.name)").font(.caption).lineLimit(1)
            Spacer(minLength: 4)
            if row.online {
                bar(label: "CPU", value: row.cpu / 100)
                bar(label: "RAM", value: row.ram)
            } else {
                Text("离线").font(.caption2).foregroundStyle(.red)
            }
        }
    }

    private func bar(label: String, value: Double) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(verbatim: "\(label) \(Int((value * 100).rounded()))%").font(.system(size: 9).monospacedDigit()).foregroundStyle(.secondary)
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.secondary.opacity(0.2))
                    Capsule().fill(value > 0.9 ? Color.red : value > 0.7 ? Color.orange : Color.accentColor)
                        .frame(width: max(2, proxy.size.width * min(max(value, 0), 1)))
                }
            }
            .frame(height: 3)
        }
        .frame(width: 54)
    }
}
