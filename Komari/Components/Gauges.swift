import SwiftUI

/// 环形占用率
struct RingGauge: View {
    let title: LocalizedStringKey
    let fraction: Double
    let caption: String

    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                Circle().stroke(Color.secondary.opacity(0.15), lineWidth: 7)
                Circle()
                    .trim(from: 0, to: min(max(fraction, 0), 1))
                    .stroke(UsageColor.color(fraction), style: StrokeStyle(lineWidth: 7, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.easeOut(duration: 0.4), value: fraction)
                Text(Format.ratio(fraction))
                    .font(.system(.footnote, design: .rounded).weight(.semibold))
                    .monospacedDigit()
            }
            .frame(width: 62, height: 62)
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(caption).font(.caption2).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
    }
}

/// 卡片里的横向占用条
struct UsageBar: View {
    let label: LocalizedStringKey
    let fraction: Double
    var detail: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(label).font(.caption2).foregroundStyle(.secondary)
                Spacer()
                Text(detail ?? Format.ratio(fraction)).font(.caption2.monospacedDigit()).foregroundStyle(.secondary)
            }
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.secondary.opacity(0.15))
                    Capsule()
                        .fill(UsageColor.color(fraction))
                        .frame(width: max(4, proxy.size.width * min(max(fraction, 0), 1)))
                        .animation(.easeOut(duration: 0.4), value: fraction)
                }
            }
            .frame(height: 5)
        }
    }
}

enum UsageColor {
    static func color(_ fraction: Double) -> Color {
        if fraction >= 0.9 { return .red }
        if fraction >= 0.7 { return .orange }
        return .accentColor
    }
}

struct OnlineDot: View {
    let online: Bool

    var body: some View {
        Circle()
            .fill(online ? Color.green : Color.red)
            .frame(width: 8, height: 8)
            .accessibilityLabel(online ? Text("在线") : Text("离线"))
    }
}

/// 到期提示徽章
struct ExpiryBadge: View {
    let daysLeft: Int

    var body: some View {
        let text = daysLeft < 0 ? String(localized: "已过期") : String(localized: "\(String(daysLeft)) 天后到期")
        Text(text)
            .font(.caption2.weight(.medium))
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(color.opacity(0.15), in: Capsule())
            .foregroundStyle(color)
    }

    private var color: Color {
        if daysLeft < 0 { return .red }
        if daysLeft <= 7 { return .orange }
        return .secondary
    }
}

/// 错误或空状态提示条
struct ErrorBanner: View {
    let message: String

    var body: some View {
        Label(message, systemImage: "exclamationmark.triangle.fill")
            .font(.footnote)
            .foregroundStyle(.orange)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
