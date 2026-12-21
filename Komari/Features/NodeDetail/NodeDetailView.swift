import SwiftUI

struct NodeDetailView: View {
    let store: NodeStore
    let uuid: String
    @State private var loader: MetricsLoader

    init(store: NodeStore, uuid: String) {
        self.store = store
        self.uuid = uuid
        _loader = State(initialValue: MetricsLoader(client: store.client, uuid: uuid))
    }

    private var node: Node? { store.node(uuid) }
    private var status: NodeStatus? { store.status(for: uuid) }
    private var client: KomariClient { store.client }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 14) {
                if let node {
                    header(node)
                    if client.isAdmin { toolsRow(node) }
                    gauges
                    liveGrid(node)
                    historySection(node)
                    pingSection
                    InfoSection(node: node, status: status)
                }
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(node?.displayName ?? "")
        .navigationBarTitleDisplayMode(.inline)
        .refreshable { await loader.load() }
        .onAppear { loader.start() }
        .onDisappear { loader.stop() }
    }

    private func header(_ node: Node) -> some View {
        HStack(spacing: 10) {
            if let region = node.region, !region.isEmpty {
                Text(verbatim: region).font(.largeTitle)
            }
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    OnlineDot(online: status?.isOnline ?? false)
                    Text(verbatim: node.displayName).font(.title3.weight(.semibold))
                }
                Text(verbatim: [node.os, node.arch].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · "))
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if let days = node.daysLeft { ExpiryBadge(daysLeft: days) }
        }
    }

    private func toolsRow(_ node: Node) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                NavigationLink { TerminalScreen(client: client, node: node) } label: {
                    ToolChip(title: "终端", icon: "terminal")
                }
                NavigationLink { FileBrowserView(client: client, node: node) } label: {
                    ToolChip(title: "文件", icon: "folder")
                }
                NavigationLink { TrafficView(client: client, node: node) } label: {
                    ToolChip(title: "流量", icon: "chart.bar.xaxis")
                }
                NavigationLink { ReturnRouteView(client: client, node: node) } label: {
                    ToolChip(title: "三网回程", icon: "point.3.connected.trianglepath.dotted")
                }
            }
        }
        .buttonStyle(.plain)
    }

    private var gauges: some View {
        HStack {
            RingGauge(title: "CPU", fraction: status?.cpuFraction ?? 0, caption: node?.cpu_cores.map { String(localized: "\(String($0)) 核") } ?? "")
            RingGauge(title: "内存", fraction: status?.ramFraction ?? 0, caption: Format.bytes(status?.ram, digits: 1))
            RingGauge(title: "磁盘", fraction: status?.diskFraction ?? 0, caption: Format.bytes(status?.disk, digits: 0))
            if (status?.swap_total ?? 0) > 0 {
                RingGauge(title: "交换", fraction: status?.swapFraction ?? 0, caption: Format.bytes(status?.swap, digits: 1))
            }
        }
        .padding(.vertical, 12)
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 14))
    }

    private func liveGrid(_ node: Node) -> some View {
        let columns = [GridItem(.adaptive(minimum: 150), spacing: 10)]
        return LazyVGrid(columns: columns, spacing: 10) {
            StatTile(title: "上传", value: Format.speed(status?.net_out), icon: "arrow.up", tint: .orange)
            StatTile(title: "下载", value: Format.speed(status?.net_in), icon: "arrow.down", tint: .blue)
            StatTile(title: "总上传", value: Format.bytes(status?.net_total_up), icon: "arrow.up.circle", tint: .orange)
            StatTile(title: "总下载", value: Format.bytes(status?.net_total_down), icon: "arrow.down.circle", tint: .blue)
            StatTile(title: "负载", value: loadText, icon: "gauge.with.dots.needle.33percent", tint: .purple)
            StatTile(title: "运行时间", value: Format.uptime(status?.uptime), icon: "clock", tint: .green)
            StatTile(title: "进程", value: countText(status?.process), icon: "list.bullet", tint: .teal)
            StatTile(title: "TCP / UDP", value: countText(status?.connections) + " / " + countText(status?.connections_udp), icon: "network", tint: .indigo)
            if let temp = status?.temp, temp > 0 {
                StatTile(title: "温度", value: String(format: "%.0f °C", temp), icon: "thermometer.medium", tint: .red)
            }
            if let quota = quotaText(node) {
                StatTile(title: "流量配额", value: quota.text, icon: "chart.pie", tint: quota.high ? .red : .mint)
            }
        }
    }

    private var loadText: String {
        let values: [Double?] = [status?.load, status?.load5, status?.load15]
        return values.map { Format.number($0) }.joined(separator: " / ")
    }

    private func countText(_ value: Double?) -> String {
        guard let value else { return "–" }
        return String(Int(value))
    }

    private func quotaText(_ node: Node) -> (text: String, high: Bool)? {
        guard let limit = node.traffic_limit, limit > 0, let status else { return nil }
        let total = Double(limit)
        let used: Double = status.trafficUsed(type: node.traffic_limit_type)
        let text: String = Format.bytes(used, digits: 1) + " / " + Format.bytes(total, digits: 0)
        return (text, used / total > 0.9)
    }

    private func historySection(_ node: Node) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("历史").font(.headline)
                if loader.isLoading { ProgressView().controlSize(.small) }
                Spacer()
            }
            Picker("时间范围", selection: $loader.range) {
                ForEach(MetricRange.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            if let error = loader.error { ErrorBanner(message: error) }
            MetricChart(title: "CPU", lines: [ChartLine(id: "cpu", label: "CPU", points: loader.points("cpu.usage"))], valueText: { Format.percent($0, digits: 0) }, yMax: 100)
            MetricChart(title: "内存", lines: memoryLines(node), valueText: { Format.bytes($0, digits: 1) })
            MetricChart(title: "网络", lines: [
                ChartLine(id: "in", label: String(localized: "下载"), points: loader.points("net.in.rate")),
                ChartLine(id: "out", label: String(localized: "上传"), points: loader.points("net.out.rate")),
            ], valueText: { Format.speed($0) })
            MetricChart(title: "负载", lines: [ChartLine(id: "load", label: String(localized: "负载"), points: loader.points("load.average"))], valueText: { Format.number($0) })
            MetricChart(title: "连接数", lines: [
                ChartLine(id: "tcp", label: "TCP", points: loader.points("connections.tcp")),
                ChartLine(id: "udp", label: "UDP", points: loader.points("connections.udp")),
            ], valueText: { String(Int($0)) })
            MetricChart(title: "磁盘", lines: [ChartLine(id: "disk", label: String(localized: "磁盘"), points: loader.points("disk.used"))], valueText: { Format.bytes($0, digits: 0) })
            if loader.hasData("gpu.usage") {
                MetricChart(title: "GPU", lines: [ChartLine(id: "gpu", label: "GPU", points: loader.points("gpu.usage"))], valueText: { Format.percent($0, digits: 0) }, yMax: 100)
            }
            if loader.hasData("temperature") {
                MetricChart(title: "温度", lines: [ChartLine(id: "temp", label: String(localized: "温度"), points: loader.points("temperature"))], valueText: { String(format: "%.0f°", $0) })
            }
        }
    }

    private func memoryLines(_ node: Node) -> [ChartLine] {
        var lines = [ChartLine(id: "ram", label: String(localized: "内存"), points: loader.points("memory.used"))]
        if (node.swap_total ?? 0) > 0 {
            lines.append(ChartLine(id: "swap", label: String(localized: "交换"), points: loader.points("swap.used")))
        }
        return lines
    }

    @ViewBuilder
    private var pingSection: some View {
        if !loader.pingSeries.isEmpty || !loader.pingStats.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text("延迟").font(.headline)
                MetricChart(
                    title: "延迟 (ms)",
                    lines: loader.pingSeries.map { series in
                        ChartLine(id: series.id, label: loader.pingName(series.taskID), points: (series.points ?? []).filter { ($0.value ?? 0) > 0 })
                    },
                    valueText: { String(format: "%.0f", $0) },
                    height: 220
                )
                PingStatsTable(stats: loader.pingStats)
            }
        }
    }
}

private struct ToolChip: View {
    let title: LocalizedStringKey
    let icon: String

    var body: some View {
        Label(title, systemImage: icon)
            .font(.subheadline.weight(.medium))
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color.accentColor.opacity(0.12), in: Capsule())
            .foregroundStyle(Color.accentColor)
    }
}

struct StatTile: View {
    let title: LocalizedStringKey
    let value: String
    let icon: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Label(title, systemImage: icon).font(.caption).foregroundStyle(tint)
            Text(verbatim: value).font(.subheadline.weight(.semibold).monospacedDigit()).lineLimit(1).minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12))
    }
}

private struct PingStatsTable: View {
    let stats: [PingMetricStat]

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("目标").frame(maxWidth: .infinity, alignment: .leading)
                Text("最新").frame(width: 56, alignment: .trailing)
                Text("平均").frame(width: 56, alignment: .trailing)
                Text("P99").frame(width: 56, alignment: .trailing)
                Text("丢包").frame(width: 52, alignment: .trailing)
            }
            .font(.caption2.weight(.semibold))
            .foregroundStyle(.secondary)
            .padding(.bottom, 6)
            ForEach(stats, id: \.self) { stat in
                Divider()
                HStack {
                    Text(verbatim: stat.name ?? stat.task_id ?? "?").lineLimit(1).frame(maxWidth: .infinity, alignment: .leading)
                    Text(verbatim: Format.latency(stat.latest)).frame(width: 56, alignment: .trailing)
                    Text(verbatim: Format.latency(stat.avg)).frame(width: 56, alignment: .trailing)
                    Text(verbatim: Format.latency(stat.p99)).frame(width: 56, alignment: .trailing)
                    Text(verbatim: Format.percent(stat.loss, digits: 1))
                        .foregroundStyle((stat.loss ?? 0) > 5 ? Color.red : Color.primary)
                        .frame(width: 52, alignment: .trailing)
                }
                .font(.caption.monospacedDigit())
                .padding(.vertical, 6)
            }
        }
        .padding()
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 14))
    }
}

private struct InfoSection: View {
    let node: Node
    let status: NodeStatus?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("系统信息").font(.headline).padding(.bottom, 8)
            row("CPU", cpuText)
            row("架构", node.arch)
            row("虚拟化", node.virtualization)
            row("系统", node.os)
            row("内核", node.kernel_version)
            if let gpu = node.gpu_name, !gpu.isEmpty, gpu != "None" { row("GPU", gpu) }
            row("内存", Format.bytes(node.mem_total))
            if (node.swap_total ?? 0) > 0 { row("交换", Format.bytes(node.swap_total)) }
            row("磁盘", Format.bytes(node.disk_total))
            row("Agent", node.version.map { $0.hasPrefix("rs-") ? "\($0) (Rust)" : $0 })
            if let ip = node.ipv4, !ip.isEmpty { row("IPv4", ip) }
            if let ip = node.ipv6, !ip.isEmpty { row("IPv6", ip) }
            if let price = priceText { row("价格", price) }
            if let date = node.expiresAt, node.daysLeft != nil { row("到期", Format.dateTime(date)) }
            if let group = node.group, !group.isEmpty { row("分组", group) }
            if !node.tagList.isEmpty { row("标签", node.tagList.joined(separator: ", ")) }
            if let remark = node.public_remark, !remark.isEmpty { row("备注", remark) }
            if let remark = node.remark, !remark.isEmpty { row("私有备注", remark) }
            row("最后上报", status?.updatedAt.map { Format.relative($0) })
        }
        .padding()
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 14))
    }

    private var cpuText: String? {
        guard let name = node.cpu_name else { return nil }
        guard let cores = node.cpu_cores else { return name }
        return name + " × " + String(cores)
    }

    private var priceText: String? {
        guard let price = node.price, price != 0 else { return nil }
        var text: String = (node.currency ?? "") + Format.number(price)
        if let cycle = node.billing_cycle, cycle > 0 { text += " / " + String(cycle) + "d" }
        return text
    }

    @ViewBuilder
    private func row(_ title: LocalizedStringKey, _ value: String?) -> some View {
        if let value, !value.isEmpty {
            HStack(alignment: .firstTextBaseline) {
                Text(title).foregroundStyle(.secondary).frame(width: 84, alignment: .leading)
                Text(verbatim: value).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading)
            }
            .font(.footnote)
            .padding(.vertical, 5)
        }
    }
}
