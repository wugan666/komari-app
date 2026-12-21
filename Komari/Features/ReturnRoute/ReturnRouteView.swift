import SwiftUI

/// 三网回程（与 AzureWare 主题 ReturnRoutePanel 相同的流程）：
/// admin:probeReturnRoute 发起采集，public:getReturnRouteHistory 读取结果，
/// 最近一次采集为 pending 时每 3 秒轮询一次。
struct ReturnRouteView: View {
    let client: KomariClient
    let node: Node

    @State private var model: ReturnRouteModel

    init(client: KomariClient, node: Node) {
        self.client = client
        self.node = node
        _model = State(initialValue: ReturnRouteModel(client: client, uuid: node.uuid))
    }

    var body: some View {
        List {
            Section {
                Picker("目标城市", selection: cityBinding) {
                    ForEach(ReturnRouteText.cities, id: \.id) { city in
                        Text(verbatim: city.name + "三网").tag(city.id)
                    }
                }
                .pickerStyle(.segmented)
                .disabled(model.starting)
                probeButton
            } header: {
                Text("三网回程线路")
            } footer: {
                Text("从此 VPS 出发，观察到国内电信、联通、移动的 IPv4 路径。")
            }

            if let error = model.error {
                Section { ErrorBanner(message: error) }
            }

            if model.pending {
                Section {
                    HStack(alignment: .top, spacing: 10) {
                        ProgressView()
                        Text("正在由节点采集 \(ReturnRouteText.cityName(model.city)) 三网路径，通常需要约 30 秒。已有结果会继续保留。")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
            } else if let attempt = model.detail?.latest_attempt, attempt.state == "failed" {
                Section {
                    Label {
                        Text(verbatim: ReturnRouteText.failure(attempt.error))
                    } icon: {
                        Image(systemName: "exclamationmark.triangle.fill")
                    }
                    .font(.footnote)
                    .foregroundStyle(.orange)
                }
            }

            if let snapshot = model.detail?.snapshot {
                snapshotSections(snapshot)
            } else if model.loading && model.detail == nil {
                Section {
                    HStack(spacing: 8) {
                        ProgressView()
                        Text("正在读取回程记录…")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                }
            } else if !model.loading && model.error == nil {
                Section {
                    emptyState
                        .frame(maxWidth: .infinity)
                        .listRowBackground(Color.clear)
                }
            }
        }
        .navigationTitle("三网回程")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Task { await model.load() }
                } label: {
                    Label("刷新回程结果", systemImage: "arrow.clockwise")
                }
                .disabled(model.loading || model.starting)
            }
        }
        .refreshable { await model.load() }
        .task { await model.start() }
        .onDisappear { model.stop() }
    }

    // MARK: - 检测按钮

    private var probeButton: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let remaining = model.remaining(now: context.date)
            let busy = model.starting || model.pending
            Button {
                Task { await model.probe() }
            } label: {
                HStack(spacing: 8) {
                    if busy {
                        ProgressView()
                    } else {
                        Image(systemName: "point.3.connected.trianglepath.dotted")
                    }
                    if busy {
                        Text("检测中")
                    } else if remaining > 0 {
                        Text("\(remaining)s 后可重测")
                            .monospacedDigit()
                    } else {
                        Text("检测回程")
                    }
                }
                .frame(maxWidth: .infinity)
            }
            .disabled(busy || remaining > 0 || model.detail == nil && model.loading)
        }
    }

    private var cityBinding: Binding<String> {
        Binding(
            get: { model.city },
            set: { next in
                guard next != model.city else { return }
                model.city = next
                model.selected = ""
                Task { await model.load(reset: true) }
            }
        )
    }

    private var selectedBinding: Binding<String> {
        Binding(
            get: { model.selected },
            set: { next in
                guard next != model.selected else { return }
                model.selected = next
                Task { await model.load() }
            }
        )
    }

    // MARK: - 结果

    @ViewBuilder
    private func snapshotSections(_ snapshot: ReturnRouteSnapshot) -> some View {
        let measured = KomariDate.parse(snapshot.measured_at)
        Section {
            HStack(spacing: 4) {
                if model.selected.isEmpty {
                    Text("最近有效采集")
                } else {
                    Text("历史采集")
                }
                Text(verbatim: "· " + Format.dateTime(measured))
                if let measured, Date().timeIntervalSince(measured) > 7 * 86_400 {
                    Text("· 已超过 7 天")
                        .foregroundStyle(.orange)
                }
            }
            .font(.footnote)
            .foregroundStyle(.secondary)
            let history = model.detail?.history ?? []
            if !history.isEmpty {
                Picker("历史记录", selection: selectedBinding) {
                    Text("最近有效结果").tag("")
                    ForEach(history) { entry in
                        Text(verbatim: Format.dateTime(KomariDate.parse(entry.finished_at ?? entry.started_at)))
                            .tag(entry.id)
                    }
                }
                .pickerStyle(.menu)
            }
        }

        ForEach(snapshot.routes ?? []) { route in
            Section {
                routeSummary(route)
                DisclosureGroup {
                    hopList(route)
                } label: {
                    HStack {
                        Label("查看逐跳路径", systemImage: "list.bullet.indent")
                        Spacer()
                        Text("\(ReturnRouteText.responseCount(route)) 个响应")
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                    .font(.footnote)
                }
            } header: {
                HStack {
                    Text(verbatim: ReturnRouteText.carrierName(route.carrier) + " · " + ReturnRouteText.cityName(snapshot.city ?? model.city))
                    Spacer()
                    if route.reached == true {
                        Text("到达目标")
                    } else {
                        Text("部分路径")
                    }
                }
            }
        }

        Section {
        } footer: {
            Text("判定基于实测跳点及已知骨干 IP 段，不代表当前网络质量。* 表示该跳未回应，不等于业务丢包；不同城市可能经过不同线路。每个城市保留最近 \(model.detail?.history_limit ?? 20) 次有效采集。")
        }
    }

    private func routeSummary(_ route: ReturnRouteRoute) -> some View {
        let classification = route.classification
        let tone = ReturnRouteText.tone(classification)
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text(verbatim: classification?.label ?? "—")
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(tone.opacity(0.14), in: RoundedRectangle(cornerRadius: 6))
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(tone.opacity(0.3)))
                    .foregroundStyle(tone)
                if let grade = classification?.grade, !grade.isEmpty {
                    Text(verbatim: grade)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            if let evidence = classification?.evidence, !evidence.isEmpty {
                Text(verbatim: evidence)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if let changed = route.changed_from, !changed.isEmpty {
                Text("上次：\(changed)")
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
        }
        .padding(.vertical, 2)
    }

    @ViewBuilder
    private func hopList(_ route: ReturnRouteRoute) -> some View {
        Text("此 VPS → \(route.target ?? "")")
            .font(.caption)
            .foregroundStyle(.secondary)
            .textSelection(.enabled)
        if let failure = route.error, !failure.isEmpty {
            Text(verbatim: ReturnRouteText.failure(failure))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        ForEach(Array((route.hops ?? []).enumerated()), id: \.offset) { _, hop in
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(verbatim: String(hop.ttl))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .frame(width: 24, alignment: .leading)
                VStack(alignment: .leading, spacing: 2) {
                    if let ip = hop.ip, !ip.isEmpty {
                        Text(verbatim: ip)
                            .font(.footnote.monospaced())
                            .textSelection(.enabled)
                    } else if hop.masked == true {
                        Text("已隐藏")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    } else {
                        Text(verbatim: "*")
                            .font(.footnote.monospaced())
                            .foregroundStyle(.secondary)
                    }
                    if let asn = hop.asn, !asn.isEmpty {
                        Text(verbatim: ReturnRouteText.asnLabel(asn))
                            .font(.caption2)
                            .foregroundStyle(Color.accentColor)
                    }
                }
                Spacer(minLength: 4)
                Text(verbatim: hop.rtt_ms.map { String(format: "%.1f ms", $0) } ?? "—")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder
    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "point.3.connected.trianglepath.dotted")
                .font(.largeTitle)
                .foregroundStyle(.tertiary)
            if model.pending {
                Text("正在采集第一份回程记录")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Text("暂无回程记录")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Text("选择目标城市，检测后可查看三网线路和逐跳依据。")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.vertical, 24)
    }
}

// MARK: - 数据（internal/returnroute/types.go、service.go）

private struct ReturnRouteHop: Decodable, Hashable {
    var ttl: Int
    var ip: String?
    var rtt_ms: Double?
    var asn: String?
    var masked: Bool?
}

private struct ReturnRouteClassification: Decodable, Hashable {
    var code: String?
    var label: String?
    var grade: String?
    var confidence: String?
    var evidence: String?
}

private struct ReturnRouteRoute: Decodable, Hashable, Identifiable {
    var carrier: String
    var target: String?
    var reached: Bool?
    var hops: [ReturnRouteHop]?
    var error: String?
    var classification: ReturnRouteClassification?
    var changed_from: String?

    var id: String { carrier }
}

private struct ReturnRouteSnapshot: Decodable {
    var id: String
    var city: String?
    var measured_at: String?
    var routes: [ReturnRouteRoute]?
}

private struct ReturnRouteAttempt: Decodable, Identifiable {
    var id: String
    var state: String?
    var started_at: String?
    var finished_at: String?
    var error: String?
    var routes: [ReturnRouteRoute]?
}

private struct ReturnRouteDetail: Decodable {
    var city: String?
    var latest_attempt: ReturnRouteAttempt?
    var snapshot: ReturnRouteSnapshot?
    var history: [ReturnRouteAttempt]?
    var history_limit: Int?
    var cooldown_seconds: Int?
}

// MARK: - 模型

@MainActor
@Observable
private final class ReturnRouteModel {
    let client: KomariClient
    let uuid: String
    var city = "beijing"
    var selected = ""
    var detail: ReturnRouteDetail?
    var loading = false
    var starting = false
    var error: String?

    private var generation = 0
    private var pollTask: Task<Void, Never>?

    init(client: KomariClient, uuid: String) {
        self.client = client
        self.uuid = uuid
    }

    var pending: Bool { detail?.latest_attempt?.state == "pending" }

    func start() async {
        if detail == nil {
            await load(reset: true)
        } else if pending && pollTask == nil {
            await load()
        }
    }

    func stop() {
        generation += 1
        pollTask?.cancel()
        pollTask = nil
        loading = false
    }

    /// 同一城市的冷却剩余秒数：最近一次采集的 started_at + cooldown_seconds - 现在
    func remaining(now: Date) -> Int {
        guard let attempt = detail?.latest_attempt, let started = KomariDate.parse(attempt.started_at) else { return 0 }
        let cooldown = Double(detail?.cooldown_seconds ?? 120)
        return max(0, Int((started.timeIntervalSince(now) + cooldown).rounded(.up)))
    }

    /// public:getReturnRouteHistory { uuid, city, id }，id 为空时取最近一次有效采集
    func load(reset: Bool = false) async {
        pollTask?.cancel()
        pollTask = nil
        generation += 1
        let version = generation
        if reset { detail = nil }
        loading = true
        error = nil
        defer {
            if version == generation { loading = false }
        }
        do {
            let result = try await client.call(
                "public:getReturnRouteHistory",
                ["uuid": uuid, "city": city, "id": selected],
                as: ReturnRouteDetail.self
            )
            guard version == generation else { return }
            detail = result
            if result.latest_attempt?.state == "pending" {
                schedulePoll()
            }
        } catch {
            if version == generation, !(error is CancellationError) {
                self.error = ReturnRouteText.requestError(error)
            }
        }
    }

    /// admin:probeReturnRoute { uuid, city } → 采集任务（ReturnRouteRecord），随后读取并轮询结果
    func probe() async {
        guard !starting, !pending else { return }
        pollTask?.cancel()
        pollTask = nil
        generation += 1
        let version = generation
        starting = true
        error = nil
        defer { starting = false }
        do {
            try await client.callJSON("admin:probeReturnRoute", ["uuid": uuid, "city": city])
            guard version == generation else { return }
            selected = ""
            await load()
        } catch {
            if version == generation {
                self.error = ReturnRouteText.requestError(error)
            }
        }
    }

    /// 轮询任务先把自己从 pollTask 上摘下再调用 load()，避免 load() 取消正在执行的自己
    private func schedulePoll() {
        pollTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(3))
            guard !Task.isCancelled, let self else { return }
            self.pollTask = nil
            await self.load()
        }
    }
}

// MARK: - 文案（与主题 utils/returnRoute.ts 一致）

private enum ReturnRouteText {
    struct City {
        let id: String
        let name: String
    }

    static let cities = [
        City(id: "beijing", name: "北京"),
        City(id: "shanghai", name: "上海"),
        City(id: "guangzhou", name: "广州"),
    ]

    static func cityName(_ id: String) -> String {
        cities.first { $0.id == id }?.name ?? id
    }

    static func carrierName(_ carrier: String) -> String {
        switch carrier {
        case "CT": return "电信"
        case "CU": return "联通"
        case "CM": return "移动"
        default: return carrier
        }
    }

    /// internal/returnroute/classify.go 中识别的骨干 ASN
    static func asnLabel(_ asn: String) -> String {
        let names = [
            "AS4809": "电信 CN2",
            "AS4134": "电信 163",
            "AS23764": "电信 CTGNet",
            "AS9929": "联通 9929",
            "AS10099": "联通 CUG",
            "AS4837": "联通 4837",
            "AS58807": "移动 CMIN2",
            "AS58453": "移动 CMI",
            "AS9808": "移动 CMNET",
        ]
        if let name = names[asn] { return asn + " · " + name }
        return asn
    }

    static func responseCount(_ route: ReturnRouteRoute) -> Int {
        (route.hops ?? []).filter { !($0.ip ?? "").isEmpty || $0.masked == true }.count
    }

    static func tone(_ classification: ReturnRouteClassification?) -> Color {
        switch classification?.confidence {
        case "inconclusive": return .gray
        case "mixed": return .orange
        default: return classification?.grade == "精品" ? .green : .blue
        }
    }

    static func failure(_ code: String?) -> String {
        switch code ?? "" {
        case "remote_control_disabled": return String(localized: "此节点已关闭远程控制，无法通过 Agent 发起检测。")
        case "python_missing": return String(localized: "节点缺少 Python 3，安装后可重新检测。")
        case "permission_denied": return String(localized: "节点进程没有原始 ICMP 权限，需要 root 或 CAP_NET_RAW。")
        case "network_unavailable": return String(localized: "节点无法发出探测包，请检查网络和 ICMP 策略。")
        case "destination_unreachable": return String(localized: "网络设备返回目标不可达，已保留此前收到的跳点。")
        case "unsupported_platform": return String(localized: "目前支持 Linux 节点的 IPv4 回程检测。")
        case "no_reply": return String(localized: "未收到有效跳点响应，暂时无法判定线路。")
        case "timed_out": return String(localized: "节点未在两分钟内回报结果，请确认 Agent 的连接状态。")
        case "offline": return String(localized: "节点当前离线，已保存的结果仍可查看。")
        case "collection_failed": return String(localized: "节点采集没有完成，请检查 Agent 的运行状态。")
        case "invalid_report": return String(localized: "节点返回的结果无法解析，未覆盖已有记录。")
        default: return String(localized: "本次采集没有完成，已保存的结果仍然保留。")
        }
    }

    /// 主控错误文本（internal/returnroute/service.go 的 Err*）映射为提示
    static func requestError(_ error: Error) -> String {
        let text = error.localizedDescription
        if text.contains("two minutes") {
            return String(localized: "同一节点、同一城市每两分钟可检测一次。")
        }
        if text.contains("already running") || text.contains("limit of four") {
            return String(localized: "检测正在执行，或四个采集名额已占满，请稍后再试。")
        }
        if text.contains("node is offline") { return failure("offline") }
        if text.contains("Linux") { return failure("unsupported_platform") }
        if let komari = error as? KomariError, komari.isPermissionDenied {
            return String(localized: "登录已失效或没有权限，请重新登录。")
        }
        let lower = text.lowercased()
        if lower.contains("not found") || lower.contains("not registered") || lower.contains("unknown method") {
            return String(localized: "主控尚未提供回程检测功能。")
        }
        return text.isEmpty ? String(localized: "暂时无法读取回程数据，请稍后重试。") : text
    }
}
