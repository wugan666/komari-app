import Charts
import SwiftUI

/// 单个节点的流量管理（对应网页 servers/TrafficButton.tsx）：
/// admin:getClientTraffic 当期用量与周期、admin:updateClientTrafficConfig 周期与限额、
/// admin:calibrateClientTraffic 校准、admin:resetClientTrafficCycle 重置；
/// 另用 public:queryMetrics（traffic.up / traffic.down，sum）汇总近 30 天每日流量。
struct TrafficView: View {
    let client: KomariClient
    let node: Node

    @State private var model: TrafficLedgerModel
    @State private var showConfig = false
    @State private var showCalibration = false
    @State private var confirmReset = false
    @State private var confirmClear = false

    init(client: KomariClient, node: Node) {
        self.client = client
        self.node = node
        _model = State(initialValue: TrafficLedgerModel(client: client, uuid: node.uuid))
    }

    var body: some View {
        List {
            if let message = model.message {
                Section {
                    Label(message, systemImage: "checkmark.circle.fill")
                        .font(.footnote)
                        .foregroundStyle(.green)
                }
            }
            if let error = model.actionError {
                Section { ErrorBanner(message: error) }
            }
            if let ledger = model.ledger {
                overview(ledger)
                dailySection
                configSection(ledger)
                calibrationSection(ledger)
            } else if let error = model.loadError {
                Section {
                    ErrorBanner(message: error)
                    Button("重试") { Task { await model.load() } }
                }
            }
        }
        .overlay {
            if model.ledger == nil && model.loadError == nil {
                ProgressView("正在加载流量数据...")
            }
        }
        .navigationTitle("流量管理")
        .refreshable { await model.reload() }
        .task { await model.start() }
        .task(id: model.message) {
            guard model.message != nil else { return }
            try? await Task.sleep(for: .seconds(3))
            if !Task.isCancelled { model.message = nil }
        }
        .sheet(isPresented: $showConfig) {
            if let ledger = model.ledger {
                TrafficConfigSheet(ledger: ledger, node: node, agentMonthRotateDay: model.agentMonthRotateDay) { payload in
                    try await model.saveConfig(payload)
                }
            }
        }
        .sheet(isPresented: $showCalibration) {
            if let ledger = model.ledger {
                TrafficCalibrationSheet(ledger: ledger) { payload in
                    try await model.calibrate(payload)
                }
            }
        }
        .alert("重置当期流量", isPresented: $confirmReset) {
            Button("确认重置", role: .destructive) { Task { await model.reset() } }
            Button("取消", role: .cancel) {}
        } message: {
            Text("将清空当前周期已统计的流量和校准值，此操作无法撤销。")
        }
        .alert("清除校准", isPresented: $confirmClear) {
            Button("清除校准", role: .destructive) { Task { await model.clearOffsets() } }
            Button("取消", role: .cancel) {}
        } message: {
            Text("用量将恢复为服务端实际统计的累计值。")
        }
    }

    // MARK: - 当期用量

    @ViewBuilder
    private func overview(_ ledger: TrafficLedgerInfo) -> some View {
        let up = Double(ledger.effective_up ?? 0)
        let down = Double(ledger.effective_down ?? 0)
        let total = up + down
        let offsetUp = Double(ledger.offset_up ?? 0)
        let offsetDown = Double(ledger.offset_down ?? 0)
        let serverManaged = ledger.isServerManaged
        let quotaType = ledger.quotaType
        let used = TrafficLedgerText.quotaUsed(type: quotaType, up: up, down: down)
        let limit = Double(ledger.traffic_limit ?? 0)
        Section {
            if serverManaged && model.agentMonthRotate {
                Label("检测到该节点被控端仍开启了 --month-rotate，建议关闭以免与服务端统计周期冲突。", systemImage: "exclamationmark.triangle.fill")
                    .font(.footnote)
                    .foregroundStyle(.orange)
            }
            TimelineView(.periodic(from: .now, by: 60)) { context in
                Text(verbatim: cycleText(ledger, now: context.date))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            if limit > 0 {
                let percent = min(100, Int((used / limit * 100).rounded()))
                let fraction = min(max(used / limit, 0), 1)
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 4) {
                        Text("配额进度")
                        Text(TrafficLedgerText.limitTypeTitle(quotaType))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(verbatim: "\(TrafficLedgerText.formatBytes(used)) / \(TrafficLedgerText.formatBytes(limit)) (\(percent)%)")
                            .font(.footnote.monospacedDigit())
                    }
                    .font(.subheadline)
                    ProgressView(value: fraction)
                        .tint(UsageColor.color(fraction))
                }
                .padding(.vertical, 2)
            }
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 4) {
                        Text("当期总计")
                        if serverManaged && (offsetUp != 0 || offsetDown != 0) {
                            Text("已校准")
                                .font(.caption2.weight(.medium))
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1)
                                .background(Color.blue.opacity(0.15), in: Capsule())
                                .foregroundStyle(.blue)
                        }
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    Text(verbatim: TrafficLedgerText.formatBytes(total))
                        .font(.headline.monospacedDigit())
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                usageColumn(title: "上传", value: up, offset: serverManaged ? offsetUp : 0)
                usageColumn(title: "下载", value: down, offset: serverManaged ? offsetDown : 0)
            }
            .padding(.vertical, 2)
            if serverManaged && !(ledger.has_baseline ?? false) {
                Text("等待节点首次上报，已保存的校准值会立即生效")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        } header: {
            Text("当期用量")
        }
    }

    private func usageColumn(title: LocalizedStringKey, value: Double, offset: Double) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(verbatim: TrafficLedgerText.formatBytes(value))
                .font(.subheadline.weight(.medium).monospacedDigit())
            if offset != 0 {
                Text("含校准 \(TrafficLedgerText.signedBytes(offset))")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func cycleText(_ ledger: TrafficLedgerInfo, now: Date) -> String {
        guard ledger.isServerManaged else { return String(localized: "跟随被控端上报") }
        let zone = ledger.displayTimezone
        let start = TrafficLedgerText.formatDate(ledger.cycle_start_at, timezone: zone)
        if let endText = ledger.cycle_end_at, let end = KomariDate.parse(endText) {
            let endLabel = TrafficLedgerText.formatDate(endText, timezone: zone)
            return start + " – " + endLabel + " · " + TrafficLedgerText.remaining(until: end, now: now)
        }
        return start + " · " + String(localized: "不自动重置")
    }

    // MARK: - 每日流量

    @ViewBuilder
    private var dailySection: some View {
        Section {
            if model.days.isEmpty {
                if model.dailyLoading {
                    ProgressView().frame(maxWidth: .infinity)
                } else if let error = model.dailyError {
                    Text(verbatim: error).font(.caption).foregroundStyle(.secondary)
                } else {
                    Text("暂无数据").font(.caption).foregroundStyle(.secondary)
                }
            } else {
                Chart(model.days) { day in
                    BarMark(
                        x: .value("日期", day.date, unit: .day),
                        y: .value("流量", day.up)
                    )
                    .foregroundStyle(by: .value("方向", "上传"))
                    BarMark(
                        x: .value("日期", day.date, unit: .day),
                        y: .value("流量", day.down)
                    )
                    .foregroundStyle(by: .value("方向", "下载"))
                }
                .chartForegroundStyleScale(["上传": Color.orange, "下载": Color.blue])
                .chartYAxis {
                    AxisMarks(position: .leading) { value in
                        AxisGridLine()
                        AxisValueLabel {
                            if let number = value.as(Double.self) {
                                Text(verbatim: Format.bytes(number, digits: 0)).font(.caption2)
                            }
                        }
                    }
                }
                .chartXAxis {
                    AxisMarks(values: .stride(by: .day, count: 7)) { _ in
                        AxisGridLine()
                        AxisValueLabel(format: .dateTime.month(.defaultDigits).day())
                    }
                }
                .frame(height: 180)
                .padding(.vertical, 4)
                let totalUp = model.days.reduce(0) { $0 + $1.up }
                let totalDown = model.days.reduce(0) { $0 + $1.down }
                HStack {
                    Text("近 30 天合计")
                    Spacer()
                    Text(verbatim: "↑ \(TrafficLedgerText.formatBytes(totalUp))  ↓ \(TrafficLedgerText.formatBytes(totalDown))")
                        .monospacedDigit()
                }
                .font(.footnote)
                .foregroundStyle(.secondary)
            }
        } header: {
            Text("每日流量")
        } footer: {
            Text("按本地日期汇总历史指标中的上传 / 下载增量，仅供参考，以当期用量为准。")
        }
    }

    // MARK: - 周期与限额

    @ViewBuilder
    private func configSection(_ ledger: TrafficLedgerInfo) -> some View {
        let mode = ledger.mode ?? "agent"
        Section {
            LabeledContent("统计方式") { Text(TrafficLedgerText.modeTitle(mode)) }
            if mode == "monthly" {
                LabeledContent("每月重置日") { Text("\(ledger.reset_day ?? 1) 日") }
            }
            if mode == "fixed_days" {
                LabeledContent("周期天数") { Text("\(ledger.interval_days ?? 30) 天") }
                if let anchor = ledger.anchorDateText {
                    LabeledContent("起始日期", value: anchor)
                }
            }
            if ledger.isServerManaged {
                LabeledContent("时区") {
                    if let zone = ledger.configuredTimezone {
                        Text(verbatim: zone)
                    } else {
                        Text("跟随全局设置")
                    }
                }
            }
            LabeledContent("流量上限") {
                if (ledger.traffic_limit ?? 0) > 0 {
                    Text(verbatim: TrafficLedgerText.formatBytes(Double(ledger.traffic_limit ?? 0)))
                } else {
                    Text("不限")
                }
            }
            LabeledContent("计算方式") { Text(TrafficLedgerText.limitTypeTitle(ledger.quotaType)) }
            if let calibrated = KomariDate.parse(ledger.calibrated_at) {
                LabeledContent("最近校准", value: TrafficLedgerText.formatDate(calibrated, timezone: ledger.displayTimezone))
            }
            Button {
                showConfig = true
            } label: {
                Label("编辑周期与限额", systemImage: "slider.horizontal.3")
            }
            .disabled(model.busy)
        } header: {
            Text("周期与限额")
        }
    }

    // MARK: - 校准与重置

    @ViewBuilder
    private func calibrationSection(_ ledger: TrafficLedgerInfo) -> some View {
        Section {
            if !ledger.isServerManaged {
                Text("当前为跟随被控端模式，切换并保存为服务端统计周期后即可校准或重置。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                Button {
                    showCalibration = true
                } label: {
                    Label("流量校准", systemImage: "dial.medium")
                }
                Button {
                    confirmClear = true
                } label: {
                    Label("清除校准", systemImage: "arrow.uturn.backward")
                }
                .disabled((ledger.offset_up ?? 0) == 0 && (ledger.offset_down ?? 0) == 0)
                Button(role: .destructive) {
                    confirmReset = true
                } label: {
                    Label("重置当期流量", systemImage: "arrow.counterclockwise")
                }
            }
        } header: {
            Text("校准与重置")
        }
        .disabled(model.busy)
    }
}

// MARK: - 数据

/// admin:getClientTraffic 的结果（clientTrafficResponse）
private struct TrafficLedgerInfo: Decodable {
    var uuid: String?
    var mode: String?
    var reset_day: Int?
    var interval_days: Int?
    var anchor_at: String?
    var anchor_date: String?
    var timezone: String?
    var cycle_start_at: String?
    var cycle_end_at: String?
    var accumulated_up: Int64?
    var accumulated_down: Int64?
    var offset_up: Int64?
    var offset_down: Int64?
    var effective_up: Int64?
    var effective_down: Int64?
    var raw_last_up: Int64?
    var raw_last_down: Int64?
    var has_baseline: Bool?
    var calibrated_at: String?
    var traffic_limit: Int64?
    var traffic_limit_type: String?
    var agent_month_rotate: Bool?
    var agent_month_rotate_day: Int?
    var agent_config_check_failed: Bool?

    var isServerManaged: Bool { (mode ?? "agent") != "agent" }

    var quotaType: String {
        let type = (traffic_limit_type ?? "").trimmingCharacters(in: .whitespaces)
        return type.isEmpty ? "sum" : type
    }

    /// 节点自己的时区；空或 "Local" 表示跟随全局设置
    var configuredTimezone: String? {
        let zone = (timezone ?? "").trimmingCharacters(in: .whitespaces)
        return zone.isEmpty || zone == "Local" ? nil : zone
    }

    var displayTimezone: TimeZone {
        configuredTimezone.flatMap { TimeZone(identifier: $0) } ?? .current
    }

    var anchorDateText: String? {
        if let date = anchor_date, !date.isEmpty { return date }
        if let at = anchor_at, at.count >= 10 { return String(at.prefix(10)) }
        return nil
    }
}

private struct TrafficDailyUsage: Identifiable {
    let date: Date
    let up: Double
    let down: Double
    var id: Date { date }
}

@MainActor
@Observable
private final class TrafficLedgerModel {
    let client: KomariClient
    let uuid: String
    var ledger: TrafficLedgerInfo?
    var loadError: String?
    var actionError: String?
    var message: String?
    var busy = false
    var agentMonthRotate = false
    var agentMonthRotateDay: Int?
    var days: [TrafficDailyUsage] = []
    var dailyLoading = false
    var dailyError: String?

    init(client: KomariClient, uuid: String) {
        self.client = client
        self.uuid = uuid
    }

    func start() async {
        guard ledger == nil else { return }
        await reload()
    }

    func reload() async {
        async let ledgerTask: Void = load()
        async let agentTask: Void = checkAgentConfig()
        async let dailyTask: Void = loadDaily()
        _ = await (ledgerTask, agentTask, dailyTask)
    }

    /// admin:getClientTraffic { uuid }
    func load() async {
        do {
            ledger = try await client.call("admin:getClientTraffic", ["uuid": uuid], as: TrafficLedgerInfo.self)
            loadError = nil
        } catch is CancellationError {
        } catch {
            loadError = String(localized: "加载流量数据失败：\(error.localizedDescription)")
        }
    }

    /// admin:getClientTraffic { uuid, check_agent_config: true }：探测被控端的 --month-rotate（不阻塞页面）
    func checkAgentConfig() async {
        do {
            let result = try await client.call("admin:getClientTraffic", ["uuid": uuid, "check_agent_config": true], as: TrafficLedgerInfo.self, timeout: 15)
            agentMonthRotate = result.agent_month_rotate == true
            let day = result.agent_month_rotate_day ?? 0
            agentMonthRotateDay = (1...31).contains(day) ? day : nil
        } catch {
            agentMonthRotate = false
            agentMonthRotateDay = nil
        }
    }

    /// public:queryMetrics：traffic.up / traffic.down 是每次上报的增量，按小时 sum 后再按本地日期汇总
    func loadDaily() async {
        dailyLoading = true
        defer { dailyLoading = false }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        let now = Date()
        let today = calendar.startOfDay(for: now)
        guard let start = calendar.date(byAdding: .day, value: -29, to: today) else { return }
        let hours = max(1, Int((now.timeIntervalSince(start) / 3600).rounded(.up)))
        let formatter = ISO8601DateFormatter()
        do {
            let response: QueryMetricsResponse = try await client.call("public:queryMetrics", [
                "metric_keys": ["traffic.up", "traffic.down"],
                "entity_id": uuid,
                "start": formatter.string(from: start),
                "end": formatter.string(from: now),
                "max_points": hours,
                "aggregation": "sum",
                "fill_empty": true,
            ], timeout: 30)
            var upByDay: [Date: Double] = [:]
            var downByDay: [Date: Double] = [:]
            for series in response.series ?? [] {
                let isUp = series.metric_key == "traffic.up"
                guard isUp || series.metric_key == "traffic.down" else { continue }
                for point in series.points ?? [] {
                    guard let value = point.value, value.isFinite, value > 0 else { continue }
                    let day = calendar.startOfDay(for: point.date)
                    if isUp {
                        upByDay[day, default: 0] += value
                    } else {
                        downByDay[day, default: 0] += value
                    }
                }
            }
            var result: [TrafficDailyUsage] = []
            for offset in 0..<30 {
                guard let day = calendar.date(byAdding: .day, value: offset, to: start) else { continue }
                result.append(TrafficDailyUsage(date: day, up: upByDay[day] ?? 0, down: downByDay[day] ?? 0))
            }
            days = result.contains { $0.up > 0 || $0.down > 0 } ? result : []
            dailyError = nil
        } catch is CancellationError {
        } catch {
            dailyError = error.localizedDescription
        }
    }

    /// admin:updateClientTrafficConfig
    func saveConfig(_ payload: [String: Any]) async throws {
        try await client.callJSON("admin:updateClientTrafficConfig", payload)
        actionError = nil
        await load()
        message = String(localized: "流量设置已保存")
    }

    /// admin:calibrateClientTraffic
    func calibrate(_ payload: [String: Any]) async throws {
        try await client.callJSON("admin:calibrateClientTraffic", payload)
        actionError = nil
        await load()
        message = String(localized: "流量校准已生效")
    }

    /// 清除校准：把目标值设为累计值（与网页 handleClearOffsets 相同）
    func clearOffsets() async {
        guard let ledger, ledger.isServerManaged else { return }
        busy = true
        defer { busy = false }
        do {
            try await client.callJSON("admin:calibrateClientTraffic", [
                "uuid": uuid,
                "target_up": ledger.accumulated_up ?? 0,
                "target_down": ledger.accumulated_down ?? 0,
                "suppress_alert": true,
                "note": String(localized: "清除校准"),
            ])
            actionError = nil
            await load()
            message = String(localized: "已清除校准偏移")
        } catch {
            actionError = String(localized: "流量校准失败：\(error.localizedDescription)")
        }
    }

    /// admin:resetClientTrafficCycle { uuid }
    func reset() async {
        busy = true
        defer { busy = false }
        do {
            try await client.callJSON("admin:resetClientTrafficCycle", ["uuid": uuid])
            actionError = nil
            await load()
            message = String(localized: "当期流量已重置")
        } catch {
            actionError = String(localized: "重置当期流量失败：\(error.localizedDescription)")
        }
    }
}

// MARK: - 周期与限额表单

private struct TrafficConfigSheet: View {
    let ledger: TrafficLedgerInfo
    let node: Node
    let agentMonthRotateDay: Int?
    let onSave: ([String: Any]) async throws -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var mode: String
    @State private var resetDay: String
    @State private var intervalDays: String
    @State private var anchorDate: String
    @State private var timezone: String
    @State private var trafficLimit: String
    @State private var limitType: String
    @State private var preserveUsage = false
    @State private var touchedResetDay = false
    @State private var touchedAnchor = false
    @State private var touchedPreserve = false
    @State private var saving = false
    @State private var error: String?

    init(ledger: TrafficLedgerInfo, node: Node, agentMonthRotateDay: Int?, onSave: @escaping ([String: Any]) async throws -> Void) {
        self.ledger = ledger
        self.node = node
        self.agentMonthRotateDay = agentMonthRotateDay
        self.onSave = onSave
        let zone = ledger.configuredTimezone ?? ""
        _mode = State(initialValue: ledger.mode ?? "agent")
        _resetDay = State(initialValue: String(ledger.reset_day ?? 1))
        _intervalDays = State(initialValue: String(ledger.interval_days ?? 30))
        _anchorDate = State(initialValue: ledger.anchorDateText ?? TrafficDates.today(timezone: zone))
        _timezone = State(initialValue: zone)
        _trafficLimit = State(initialValue: TrafficLedgerText.formatBytes(Double(ledger.traffic_limit ?? 0)))
        _limitType = State(initialValue: ledger.quotaType)
    }

    private var switchingFromAgent: Bool { !ledger.isServerManaged && mode != "agent" }
    private var effectiveUp: Double { Double(ledger.effective_up ?? 0) }
    private var effectiveDown: Double { Double(ledger.effective_down ?? 0) }

    private var showAutofillHint: Bool {
        switchingFromAgent && agentMonthRotateDay != nil
            && ((mode == "monthly" && !touchedResetDay) || (mode == "fixed_days" && !touchedAnchor))
    }

    var body: some View {
        NavigationStack {
            Form {
                if let error {
                    Section { ErrorBanner(message: error) }
                }
                Section {
                    Picker("统计方式", selection: modeBinding) {
                        ForEach(TrafficLedgerText.modes, id: \.self) { value in
                            Text(TrafficLedgerText.modeTitle(value)).tag(value)
                        }
                    }
                    if mode == "monthly" {
                        LabeledContent("每月重置日") {
                            TextField("1", text: resetDayBinding)
                                .keyboardType(.numberPad)
                                .multilineTextAlignment(.trailing)
                        }
                    }
                    if mode == "fixed_days" {
                        LabeledContent("周期天数") {
                            TextField("30", text: $intervalDays)
                                .keyboardType(.numberPad)
                                .multilineTextAlignment(.trailing)
                        }
                        DatePicker("起始日期", selection: anchorBinding, displayedComponents: .date)
                    }
                    if mode != "agent" {
                        LabeledContent("时区") {
                            HStack(spacing: 6) {
                                TextField("留空跟随全局设置", text: $timezone)
                                    .multilineTextAlignment(.trailing)
                                    .textInputAutocapitalization(.never)
                                    .autocorrectionDisabled()
                                Menu {
                                    Button("跟随全局设置") { timezone = "" }
                                    ForEach(TrafficLedgerText.timezoneSuggestions, id: \.self) { zone in
                                        Button { timezone = zone } label: { Text(verbatim: zone) }
                                    }
                                } label: {
                                    Image(systemName: "globe")
                                }
                            }
                        }
                    }
                } header: {
                    Text("统计周期")
                } footer: {
                    if mode == "monthly" {
                        Text("设为 29~31 日时，小月自动对齐当月最后一天。")
                    }
                }

                Section {
                    LabeledContent("流量上限") {
                        TextField("0 B", text: $trafficLimit)
                            .multilineTextAlignment(.trailing)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    }
                    Picker("计算方式", selection: $limitType) {
                        ForEach(TrafficLedgerText.limitTypes, id: \.self) { value in
                            Text(TrafficLedgerText.limitTypeTitle(value)).tag(value)
                        }
                    }
                } header: {
                    Text("限额")
                } footer: {
                    Text("支持如 100 GB / 512 MiB / 2T（最大 PB），0 B 表示不限。")
                }

                if switchingFromAgent && (effectiveUp + effectiveDown > 0 || showAutofillHint) {
                    Section {
                        if effectiveUp + effectiveDown > 0 {
                            Toggle(isOn: preserveBinding) {
                                Text("保留当前用量作为初始偏移（上传 \(TrafficLedgerText.formatBytes(effectiveUp)) / 下载 \(TrafficLedgerText.formatBytes(effectiveDown))）")
                            }
                        }
                        if showAutofillHint, let day = agentMonthRotateDay {
                            Text("已检测到被控端 --month-rotate（每月 \(day) 日），已自动填入对应日期。")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                if (node.billing_cycle ?? 0) > 0 {
                    Section {
                        Button("填入账单周期") { fillBilling() }
                    } footer: {
                        Text("按节点的计费周期（\(node.billing_cycle ?? 0) 天）与到期日设置为固定天数周期。")
                    }
                }
            }
            .navigationTitle("周期与限额")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if saving {
                        ProgressView()
                    } else {
                        Button("保存设置") { Task { await save() } }
                    }
                }
            }
            .onAppear { applyAutofill() }
            .onChange(of: mode) { _, _ in applyAutofill() }
            .interactiveDismissDisabled(saving)
        }
    }

    // MARK: 绑定

    private var modeBinding: Binding<String> {
        Binding(
            get: { mode },
            set: { next in
                if next == "fixed_days" && anchorDate.isEmpty {
                    anchorDate = TrafficDates.today(timezone: timezone)
                }
                mode = next
            }
        )
    }

    private var resetDayBinding: Binding<String> {
        Binding(get: { resetDay }, set: { resetDay = $0; touchedResetDay = true })
    }

    private var anchorBinding: Binding<Date> {
        Binding(
            get: { TrafficDates.pickerDate(ymd: anchorDate) ?? Date() },
            set: { anchorDate = TrafficDates.ymd(fromPicker: $0); touchedAnchor = true }
        )
    }

    private var preserveBinding: Binding<Bool> {
        Binding(get: { preserveUsage }, set: { preserveUsage = $0; touchedPreserve = true })
    }

    /// 从跟随被控端切到服务端模式时，若检测到被控端配置了 --month-rotate，自动填入日期并默认保留当前用量
    private func applyAutofill() {
        guard !ledger.isServerManaged, let day = agentMonthRotateDay, mode != "agent" else { return }
        if mode == "monthly" && !touchedResetDay {
            resetDay = String(day)
        }
        if mode == "fixed_days" && !touchedAnchor {
            anchorDate = TrafficDates.lastResetDate(day: day, timezone: timezone)
        }
        if !touchedPreserve && (effectiveUp > 0 || effectiveDown > 0) {
            preserveUsage = true
        }
    }

    private func fillBilling() {
        let cycle = node.billing_cycle ?? 0
        guard cycle > 0 else {
            error = String(localized: "该节点未设置账单周期")
            return
        }
        let raw = String((node.expired_at ?? "").prefix(10))
        touchedAnchor = true
        anchorDate = !raw.isEmpty && !raw.hasPrefix("0001-") ? raw : TrafficDates.today(timezone: timezone)
        intervalDays = String(cycle)
        mode = "fixed_days"
    }

    // MARK: 保存（校验与网页 handleConfigSave 一致）

    private func save() async {
        guard let limit = TrafficLedgerText.parseBytes(trafficLimit), limit >= 0 else {
            error = String(localized: "无法解析该数值，支持如 100 GB / 512 MiB / 2T（最大 PB）")
            return
        }
        let resetValue = Int(resetDay.trimmingCharacters(in: .whitespaces))
        let intervalValue = Int(intervalDays.trimmingCharacters(in: .whitespaces))
        if mode == "monthly" && !(1...31).contains(resetValue ?? 0) {
            error = String(localized: "每月重置日须为 1~31 的整数")
            return
        }
        if mode == "fixed_days" && !(1...36500).contains(intervalValue ?? 0) {
            error = String(localized: "周期天数须为 1~36500 的整数")
            return
        }
        if mode == "fixed_days" && !TrafficDates.isYMD(anchorDate) {
            error = String(localized: "起始日期无效")
            return
        }
        let zone = timezone.trimmingCharacters(in: .whitespaces)
        if !zone.isEmpty && TimeZone(identifier: zone) == nil {
            error = String(localized: "时区无效，请填写 IANA 时区，如 Asia/Shanghai")
            return
        }
        var payload: [String: Any] = [
            "uuid": node.uuid,
            "mode": mode,
            "reset_day": resetValue ?? 1,
            "interval_days": intervalValue ?? 30,
            "timezone": zone,
            "traffic_limit": limit,
            "traffic_limit_type": limitType,
        ]
        if mode == "fixed_days" {
            payload["anchor_date"] = anchorDate
        }
        if switchingFromAgent && preserveUsage {
            payload["preserve_current_usage"] = true
        }
        error = nil
        saving = true
        defer { saving = false }
        do {
            try await onSave(payload)
            dismiss()
        } catch {
            self.error = String(localized: "保存流量设置失败：\(error.localizedDescription)")
        }
    }
}

// MARK: - 流量校准表单

private enum TrafficCalibrationMode: String, CaseIterable, Identifiable {
    case targets, total, deltas
    var id: String { rawValue }

    var title: LocalizedStringKey {
        switch self {
        case .targets: return "按实际用量"
        case .total: return "按总流量"
        case .deltas: return "按差值增减"
        }
    }
}

private enum TrafficCalibrationValue {
    case absent
    case invalid
    case value(Int64)
}

private struct TrafficCalibrationSheet: View {
    let ledger: TrafficLedgerInfo
    let onApply: ([String: Any]) async throws -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var mode: TrafficCalibrationMode = .targets
    @State private var targetUp: String
    @State private var targetDown: String
    @State private var targetTotal: String
    @State private var deltaUp = ""
    @State private var deltaDown = ""
    @State private var suppressAlert = true
    @State private var note = ""
    @State private var saving = false
    @State private var error: String?

    init(ledger: TrafficLedgerInfo, onApply: @escaping ([String: Any]) async throws -> Void) {
        self.ledger = ledger
        self.onApply = onApply
        let up = Double(ledger.effective_up ?? 0)
        let down = Double(ledger.effective_down ?? 0)
        _targetUp = State(initialValue: TrafficLedgerText.formatBytes(up))
        _targetDown = State(initialValue: TrafficLedgerText.formatBytes(down))
        _targetTotal = State(initialValue: TrafficLedgerText.formatBytes(up + down))
    }

    private var availableModes: [TrafficCalibrationMode] {
        ledger.quotaType == "sum" ? [.targets, .total, .deltas] : [.targets, .deltas]
    }

    var body: some View {
        NavigationStack {
            Form {
                if let error {
                    Section { ErrorBanner(message: error) }
                }
                Section {
                    Picker("校准方式", selection: $mode) {
                        ForEach(availableModes) { item in
                            Text(item.title).tag(item)
                        }
                    }
                    .pickerStyle(.segmented)
                    switch mode {
                    case .total:
                        field("实际总流量", text: $targetTotal, placeholder: "0 B")
                    case .targets:
                        field("实际上传", text: $targetUp, placeholder: "0 B")
                        field("实际下载", text: $targetDown, placeholder: "0 B")
                    case .deltas:
                        field("上传增减", text: $deltaUp, placeholder: "+/- 10 GB")
                        field("下载增减", text: $deltaDown, placeholder: "+/- 10 GB")
                    }
                } footer: {
                    if let preview {
                        Text("校准后：上传 \(TrafficLedgerText.formatBytes(preview.up))（偏移 \(TrafficLedgerText.signedBytes(preview.offsetUp))）· 下载 \(TrafficLedgerText.formatBytes(preview.down))（偏移 \(TrafficLedgerText.signedBytes(preview.offsetDown))）")
                    }
                }
                Section {
                    Toggle("本次校准不触发流量告警", isOn: $suppressAlert)
                    TextField("备注（可选，如：对齐商家后台）", text: $note)
                }
            }
            .navigationTitle("流量校准")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if saving {
                        ProgressView()
                    } else {
                        Button("应用校准") { Task { await apply() } }
                            .disabled(preview == nil)
                    }
                }
            }
            .interactiveDismissDisabled(saving)
        }
    }

    private func field(_ title: LocalizedStringKey, text: Binding<String>, placeholder: String) -> some View {
        LabeledContent(title) {
            TextField(placeholder, text: text)
                .multilineTextAlignment(.trailing)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
        }
    }

    private struct Preview {
        let up: Double
        let down: Double
        let offsetUp: Double
        let offsetDown: Double
    }

    /// 预览与主控 Calibrate 语义一致（与网页的预览计算相同）；nil 表示当前输入无效
    private var preview: Preview? {
        guard ledger.isServerManaged else { return nil }
        let effectiveUp = Double(ledger.effective_up ?? 0)
        let effectiveDown = Double(ledger.effective_down ?? 0)
        let effectiveTotal = effectiveUp + effectiveDown
        let accumulatedUp = Double(ledger.accumulated_up ?? 0)
        let accumulatedDown = Double(ledger.accumulated_down ?? 0)
        var offsetUp = Double(ledger.offset_up ?? 0)
        var offsetDown = Double(ledger.offset_down ?? 0)
        switch mode {
        case .total:
            guard ledger.quotaType == "sum", case let .value(total) = TrafficLedgerText.parseCalibration(targetTotal, signed: false) else { return nil }
            let totalValue = Double(total)
            let splitUp = effectiveTotal > 0 ? (totalValue * effectiveUp / effectiveTotal).rounded(.down) : totalValue
            let splitDown = totalValue - splitUp
            offsetUp = splitUp - accumulatedUp
            offsetDown = splitDown - accumulatedDown
        case .targets, .deltas:
            let isDelta = mode == .deltas
            let upValue = TrafficLedgerText.parseCalibration(isDelta ? deltaUp : targetUp, signed: isDelta)
            let downValue = TrafficLedgerText.parseCalibration(isDelta ? deltaDown : targetDown, signed: isDelta)
            if case .invalid = upValue { return nil }
            if case .invalid = downValue { return nil }
            if case .absent = upValue, case .absent = downValue { return nil }
            if case let .value(value) = upValue {
                offsetUp = isDelta ? offsetUp + Double(value) : Double(value) - accumulatedUp
            }
            if case let .value(value) = downValue {
                offsetDown = isDelta ? offsetDown + Double(value) : Double(value) - accumulatedDown
            }
        }
        return Preview(
            up: max(0, accumulatedUp + offsetUp),
            down: max(0, accumulatedDown + offsetDown),
            offsetUp: offsetUp,
            offsetDown: offsetDown
        )
    }

    /// admin:calibrateClientTraffic { uuid, target_up?, target_down?, target_total?, delta_up?, delta_down?, suppress_alert, note? }
    private func apply() async {
        var payload: [String: Any] = ["uuid": ledger.uuid ?? "", "suppress_alert": suppressAlert]
        let trimmedNote = note.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedNote.isEmpty { payload["note"] = trimmedNote }
        switch mode {
        case .total:
            guard case let .value(total) = TrafficLedgerText.parseCalibration(targetTotal, signed: false) else {
                error = String(localized: "实际总流量无效")
                return
            }
            payload["target_total"] = total
        case .targets, .deltas:
            let isDelta = mode == .deltas
            let upValue = TrafficLedgerText.parseCalibration(isDelta ? deltaUp : targetUp, signed: isDelta)
            let downValue = TrafficLedgerText.parseCalibration(isDelta ? deltaDown : targetDown, signed: isDelta)
            var hasValue = false
            if case .invalid = upValue { error = String(localized: "上传数值无效"); return }
            if case .invalid = downValue { error = String(localized: "下载数值无效"); return }
            if case let .value(value) = upValue {
                payload[isDelta ? "delta_up" : "target_up"] = value
                hasValue = true
            }
            if case let .value(value) = downValue {
                payload[isDelta ? "delta_down" : "target_down"] = value
                hasValue = true
            }
            guard hasValue else {
                error = String(localized: "请至少填写一项")
                return
            }
        }
        error = nil
        saving = true
        defer { saving = false }
        do {
            try await onApply(payload)
            dismiss()
        } catch {
            self.error = String(localized: "流量校准失败：\(error.localizedDescription)")
        }
    }
}

// MARK: - 文案与单位（utils/unitHelper.ts 的移植）

private enum TrafficLedgerText {
    static let modes = ["agent", "monthly", "fixed_days", "manual"]
    static let limitTypes = ["sum", "max", "min", "up", "down"]
    static let timezoneSuggestions = [
        "UTC", "Asia/Shanghai", "Asia/Hong_Kong", "Asia/Taipei", "Asia/Tokyo", "Asia/Singapore",
        "Asia/Jakarta", "Asia/Kolkata", "Europe/London", "Europe/Berlin", "America/New_York",
        "America/Los_Angeles", "Australia/Sydney",
    ]

    static func modeTitle(_ mode: String) -> LocalizedStringKey {
        switch mode {
        case "agent": return "跟随被控端（默认）"
        case "monthly": return "按月重置"
        case "fixed_days": return "按固定天数"
        case "manual": return "手动重置"
        default: return LocalizedStringKey(mode)
        }
    }

    static func limitTypeTitle(_ type: String) -> LocalizedStringKey {
        switch type {
        case "sum": return "总和"
        case "max": return "取最大"
        case "min": return "取最小"
        case "up": return "仅上传"
        case "down": return "仅下载"
        default: return LocalizedStringKey(type)
        }
    }

    static func quotaUsed(type: String, up: Double, down: Double) -> Double {
        switch type {
        case "up": return up
        case "down": return down
        case "max": return max(up, down)
        case "min": return min(up, down)
        default: return up + down
        }
    }

    /// formatBytes：B 不带小数；≥1 GB 两位小数；其余超过 99.99 时一位小数，否则两位
    static func formatBytes(_ bytes: Double) -> String {
        guard bytes.isFinite else { return "0 B" }
        let units = ["B", "KB", "MB", "GB", "TB", "PB"]
        var size = bytes
        var index = 0
        while size >= 1024 && index < units.count - 1 {
            size /= 1024
            index += 1
        }
        if index == 0 { return "\(Int64(size.rounded())) B" }
        if index >= 2 && bytes >= 1024 * 1024 * 1024 { return String(format: "%.2f %@", size, units[index]) }
        if size > 99.99 { return String(format: "%.1f %@", size, units[index]) }
        return String(format: "%.2f %@", size, units[index])
    }

    static func signedBytes(_ value: Double) -> String {
        if value == 0 { return "0 B" }
        let formatted = formatBytes(abs(value))
        return value > 0 ? "+" + formatted : "-" + formatted
    }

    private static let byteUnits: [(String, Double)] = {
        let groups: [(names: [String], multiplier: Double)] = [
            (["b", "byte", "bytes"], 1),
            (["k", "kb", "ki", "kib", "kilobyte"], 1024),
            (["m", "mb", "mi", "mib", "megabyte"], 1_048_576),
            (["g", "gb", "gi", "gib", "gigabyte"], 1_073_741_824),
            (["t", "tb", "ti", "tib", "terabyte"], 1_099_511_627_776),
            (["p", "pb", "pi", "pib", "petabyte"], 1_125_899_906_842_624),
        ]
        var units: [(String, Double)] = []
        for group in groups {
            for name in group.names {
                units.append((name, group.multiplier))
            }
        }
        // 最长的单位优先匹配（与网页 stringToBytes 相同）
        return units.sorted { $0.0.count > $1.0.count }
    }()

    /// stringToBytes：空字符串为 0；无法解析返回 nil
    static func parseBytes(_ text: String) -> Int64? {
        if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return 0 }
        let clean = String(text.lowercased().replacingOccurrences(of: ",", with: "").filter { !$0.isWhitespace })
        var multiplier: Double = 1
        var numeric = clean
        for (unit, value) in byteUnits where clean.hasSuffix(unit) {
            multiplier = value
            numeric = String(clean.dropLast(unit.count))
            break
        }
        if numeric.isEmpty { numeric = "1" }
        guard isSizeNumber(numeric), let value = Double(numeric), value.isFinite else { return nil }
        let result = (value * multiplier).rounded()
        guard result.isFinite, result < 9.0e18 else { return nil }
        return Int64(result)
    }

    /// /^(?:\d+(?:\.\d*)?|\.\d+)$/
    private static func isSizeNumber(_ text: String) -> Bool {
        let isDigit: (Character) -> Bool = { $0 >= "0" && $0 <= "9" }
        let parts = text.split(separator: ".", omittingEmptySubsequences: false)
        switch parts.count {
        case 1:
            return !parts[0].isEmpty && parts[0].allSatisfy(isDigit)
        case 2:
            if parts[0].isEmpty { return !parts[1].isEmpty && parts[1].allSatisfy(isDigit) }
            return parts[0].allSatisfy(isDigit) && parts[1].allSatisfy(isDigit)
        default:
            return false
        }
    }

    /// parseCalibrationValue：signed 时允许 +/- 前缀
    static func parseCalibration(_ text: String, signed: Bool) -> TrafficCalibrationValue {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return .absent }
        if signed && trimmed.hasPrefix("-") {
            if trimmed.count == 1 { return .invalid }
            guard let parsed = parseBytes(String(trimmed.dropFirst())) else { return .invalid }
            return .value(-parsed)
        }
        if signed && trimmed == "+" { return .invalid }
        guard let parsed = parseBytes(trimmed.hasPrefix("+") ? String(trimmed.dropFirst()) : trimmed) else { return .invalid }
        return .value(parsed)
    }

    static func formatDate(_ text: String?, timezone: TimeZone) -> String {
        guard let date = KomariDate.parse(text) else { return "—" }
        return formatDate(date, timezone: timezone)
    }

    static func formatDate(_ date: Date, timezone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        formatter.timeZone = timezone
        return formatter.string(from: date)
    }

    static func remaining(until end: Date, now: Date) -> String {
        let diff = end.timeIntervalSince(now)
        guard diff > 0 else { return String(localized: "等待周期重置") }
        let totalMinutes = Int((diff / 60).rounded(.up))
        let days = totalMinutes / 1440
        let hours = (totalMinutes % 1440) / 60
        let minutes = totalMinutes % 60
        if days > 0 { return String(localized: "剩余 \(days) 天 \(hours) 小时") }
        return String(localized: "剩余 \(hours) 小时 \(minutes) 分钟")
    }
}

/// 起始日期在表单里是 YYYY-MM-DD 字符串（与网页一致），DatePicker 用本地日历的同一天显示
private enum TrafficDates {
    private static func calendar(_ zone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar
    }

    private static func zone(_ identifier: String) -> TimeZone {
        let trimmed = identifier.trimmingCharacters(in: .whitespaces)
        if trimmed.isEmpty || trimmed == "Local" { return .current }
        return TimeZone(identifier: trimmed) ?? .current
    }

    static func format(year: Int, month: Int, day: Int) -> String {
        String(format: "%04d-%02d-%02d", year, month, day)
    }

    static func today(timezone: String) -> String {
        let parts = calendar(zone(timezone)).dateComponents([.year, .month, .day], from: Date())
        return format(year: parts.year ?? 1970, month: parts.month ?? 1, day: parts.day ?? 1)
    }

    /// lastResetDateString：最近一次（含今天）每月 resetDay 日对应的日期，小月取月末
    static func lastResetDate(day resetDay: Int, timezone: String) -> String {
        let cal = calendar(zone(timezone))
        let parts = cal.dateComponents([.year, .month, .day], from: Date())
        let year = parts.year ?? 1970
        let month = parts.month ?? 1
        let today = parts.day ?? 1
        func daysIn(_ year: Int, _ month: Int) -> Int {
            var components = DateComponents()
            components.year = year
            components.month = month
            components.day = 1
            guard let date = cal.date(from: components), let range = cal.range(of: .day, in: .month, for: date) else { return 28 }
            return range.count
        }
        let thisMonthDay = min(resetDay, daysIn(year, month))
        if today >= thisMonthDay { return format(year: year, month: month, day: thisMonthDay) }
        let previousMonth = month == 1 ? 12 : month - 1
        let previousYear = month == 1 ? year - 1 : year
        return format(year: previousYear, month: previousMonth, day: min(resetDay, daysIn(previousYear, previousMonth)))
    }

    static func isYMD(_ text: String) -> Bool {
        let parts = text.split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 3, parts[0].count == 4, parts[1].count == 2, parts[2].count == 2 else { return false }
        return parts.allSatisfy { $0.allSatisfy { $0 >= "0" && $0 <= "9" } }
    }

    static func pickerDate(ymd: String) -> Date? {
        guard isYMD(ymd) else { return nil }
        let parts = ymd.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        var components = DateComponents()
        components.year = parts[0]
        components.month = parts[1]
        components.day = parts[2]
        components.hour = 12
        return calendar(.current).date(from: components)
    }

    static func ymd(fromPicker date: Date) -> String {
        let parts = calendar(.current).dateComponents([.year, .month, .day], from: date)
        return format(year: parts.year ?? 1970, month: parts.month ?? 1, day: parts.day ?? 1)
    }
}
