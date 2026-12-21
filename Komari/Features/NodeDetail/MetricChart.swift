import Charts
import SwiftUI

struct ChartLine: Identifiable {
    let id: String
    let label: String
    let points: [MetricPoint]
}

/// 折线图：多条线按 label 着色；valueText 负责纵轴与数值格式。
struct MetricChart: View {
    let title: LocalizedStringKey
    let lines: [ChartLine]
    var valueText: (Double) -> String = { Format.number($0) }
    var yMax: Double? = nil
    var height: CGFloat = 160

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title).font(.subheadline.weight(.semibold))
                Spacer()
                if let latest = lines.first?.points.last?.value, lines.count == 1 {
                    Text(verbatim: valueText(latest)).font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                }
            }
            if lines.allSatisfy({ $0.points.isEmpty }) {
                Text("暂无数据")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: height * 0.6)
            } else {
                chart.frame(height: height)
            }
        }
        .padding()
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 14))
    }

    @ViewBuilder
    private var chart: some View {
        let base = Chart {
            ForEach(lines) { line in
                ForEach(line.points, id: \.date) { point in
                    LineMark(
                        x: .value("Time", point.date),
                        y: .value("Value", point.value ?? 0)
                    )
                    .foregroundStyle(by: .value("Series", line.label))
                    .interpolationMethod(.monotone)
                    .lineStyle(StrokeStyle(lineWidth: 1.5))
                }
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading) { value in
                AxisGridLine()
                AxisValueLabel {
                    if let number = value.as(Double.self) {
                        Text(verbatim: valueText(number)).font(.caption2)
                    }
                }
            }
        }
        .chartLegend(lines.count > 1 ? .visible : .hidden)
        if let yMax {
            base.chartYScale(domain: 0...yMax)
        } else {
            base
        }
    }
}
