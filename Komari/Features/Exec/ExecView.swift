import SwiftUI
import UIKit

/// 批量执行命令：选择在线节点，admin:exec 下发并同步等待几秒；未全部完成时每 2 秒轮询
/// admin:getTaskResultsByTaskId，直到所有节点返回结果、到达超时时间或用户停止。
/// 开启了两步验证的账号需要在参数里带 2fa_code（主控对 admin:exec 做敏感操作校验）。
struct ExecView: View {
    let client: KomariClient
    let store: NodeStore

    @State private var model: ExecModel
    @State private var search = ""
    @State private var twoFactorCode = ""
    @AppStorage("komari.exec.history") private var historyJSON = "[]"

    init(client: KomariClient, store: NodeStore) {
        self.client = client
        self.store = store
        _model = State(initialValue: ExecModel(client: client, store: store))
    }

    var body: some View {
        List {
            commandSection
            if !model.targets.isEmpty {
                resultsSection
            }
            nodesSection
        }
        .searchable(text: $search, prompt: Text("搜索节点"))
        .navigationTitle("批量命令")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                historyMenu
            }
        }
        .alert("需要两步验证", isPresented: $model.needsTwoFactor) {
            TextField("验证码", text: $twoFactorCode)
                .keyboardType(.numberPad)
                .textContentType(.oneTimeCode)
            Button("取消", role: .cancel) { twoFactorCode = "" }
            Button("验证并执行") {
                let code = twoFactorCode.trimmingCharacters(in: .whitespacesAndNewlines)
                twoFactorCode = ""
                Task { await run(code: code) }
            }
        } message: {
            if let hint = model.twoFactorHint {
                Text(verbatim: hint)
            } else {
                Text("远程执行属于敏感操作，请输入两步验证码")
            }
        }
        .alert("执行失败", isPresented: errorPresented) {
            Button("好", role: .cancel) {}
        } message: {
            Text(verbatim: model.errorMessage ?? "")
        }
    }

    // MARK: 命令

    private var commandSection: some View {
        Section {
            ExecCommandTextView(text: $model.command)
                .frame(height: 140)
                .overlay(alignment: .topLeading) {
                    if model.command.isEmpty {
                        Text("输入要执行的命令，例如 uptime")
                            .font(.system(.callout, design: .monospaced))
                            .foregroundStyle(.tertiary)
                            .padding(.top, 8)
                            .padding(.leading, 5)
                            .allowsHitTesting(false)
                    }
                }
            Picker("超时时间", selection: $model.timeout) {
                ForEach(ExecModel.timeoutOptions, id: \.self) { seconds in
                    timeoutLabel(seconds).tag(seconds)
                }
            }
            runButton
        } header: {
            Text("命令")
        } footer: {
            Text("Linux / macOS 使用 sh 执行，Windows 使用 PowerShell。超过超时时间仍未返回的节点标记为超时。")
        }
    }

    @ViewBuilder
    private var runButton: some View {
        if model.isPolling {
            Button(role: .destructive) {
                model.stopPolling()
            } label: {
                HStack {
                    Spacer()
                    Label("停止等待", systemImage: "stop.circle")
                    Spacer()
                }
            }
        } else {
            Button {
                Task { await run() }
            } label: {
                HStack(spacing: 8) {
                    Spacer()
                    if model.isRunning {
                        ProgressView()
                        Text("执行中…")
                    } else {
                        Label("执行", systemImage: "play.fill")
                    }
                    Spacer()
                }
                .font(.body.weight(.semibold))
            }
            .disabled(!model.canRun)
        }
    }

    private func timeoutLabel(_ seconds: Int) -> Text {
        if seconds < 60 { return Text("\(seconds) 秒") }
        return Text("\(seconds / 60) 分钟")
    }

    // MARK: 结果

    private var resultsSection: some View {
        Section {
            ForEach(model.targets, id: \.self) { uuid in
                ExecResultRow(
                    name: displayName(uuid),
                    result: model.results[uuid],
                    state: model.state(for: uuid),
                    expanded: expandedBinding(uuid)
                )
            }
        } header: {
            HStack {
                Text("执行结果")
                Spacer()
                Text(verbatim: "\(model.finishedCount)/\(model.targets.count)")
                    .monospacedDigit()
            }
        } footer: {
            if let taskID = model.taskID {
                Text(verbatim: "Task ID: " + taskID)
                    .textSelection(.enabled)
            }
        }
    }

    private func expandedBinding(_ uuid: String) -> Binding<Bool> {
        Binding(
            get: { model.expanded.contains(uuid) },
            set: { isExpanded in
                if isExpanded {
                    model.expanded.insert(uuid)
                } else {
                    model.expanded.remove(uuid)
                }
            }
        )
    }

    // MARK: 节点

    private var nodesSection: some View {
        Section {
            HStack {
                Button("全选在线") {
                    model.select(filteredNodes.filter { isOnline($0) }.map(\.uuid))
                }
                Spacer()
                Button("全不选") {
                    model.deselectAll()
                }
                .disabled(model.selected.isEmpty)
            }
            .buttonStyle(.borderless)
            .font(.subheadline)
            if filteredNodes.isEmpty {
                Text("没有匹配的节点")
                    .foregroundStyle(.secondary)
            }
            ForEach(filteredNodes) { node in
                nodeRow(node)
            }
        } header: {
            Text("目标节点（已选 \(model.selected.count)）")
        }
    }

    private func nodeRow(_ node: Node) -> some View {
        let online = isOnline(node)
        let selected = model.selected.contains(node.uuid)
        return Button {
            model.toggle(node.uuid)
        } label: {
            HStack(spacing: 10) {
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(selected ? Color.accentColor : Color.secondary)
                OnlineDot(online: online)
                if let region = node.region, !region.isEmpty {
                    Text(verbatim: region)
                }
                Text(verbatim: node.displayName)
                    .foregroundStyle(online ? Color.primary : Color.secondary)
                    .lineLimit(1)
                Spacer()
                if !online {
                    Text("离线")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!online && !selected)
    }

    private var filteredNodes: [Node] {
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let matched = store.nodes.filter { node in
            guard !query.isEmpty else { return true }
            return node.displayName.lowercased().contains(query)
                || (node.region ?? "").lowercased().contains(query)
                || (node.group ?? "").lowercased().contains(query)
                || node.tagList.contains { $0.lowercased().contains(query) }
                || node.uuid.lowercased().hasPrefix(query)
        }
        return matched.filter { isOnline($0) } + matched.filter { !isOnline($0) }
    }

    private func isOnline(_ node: Node) -> Bool {
        store.status(for: node.uuid)?.isOnline ?? false
    }

    private func displayName(_ uuid: String) -> String {
        store.node(uuid)?.displayName ?? String(uuid.prefix(8))
    }

    // MARK: 历史

    private var history: [String] {
        guard let data = historyJSON.data(using: .utf8),
              let list = try? JSONDecoder().decode([String].self, from: data) else { return [] }
        return list
    }

    private func remember(_ command: String) {
        var list = history.filter { $0 != command }
        list.insert(command, at: 0)
        if list.count > 20 { list = Array(list.prefix(20)) }
        if let data = try? JSONEncoder().encode(list), let text = String(data: data, encoding: .utf8) {
            historyJSON = text
        }
    }

    private var historyMenu: some View {
        Menu {
            let items = history
            if items.isEmpty {
                Text("暂无历史命令")
            } else {
                ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                    Button {
                        model.command = item
                    } label: {
                        Text(verbatim: menuTitle(item))
                    }
                }
                Divider()
                Button("清空历史", role: .destructive) {
                    historyJSON = "[]"
                }
            }
        } label: {
            Label("历史命令", systemImage: "clock.arrow.circlepath")
        }
    }

    private func menuTitle(_ command: String) -> String {
        let firstLine = command.split(separator: "\n", omittingEmptySubsequences: true).first.map(String.init) ?? command
        let trimmed = firstLine.trimmingCharacters(in: .whitespaces)
        let lineCount = command.split(separator: "\n", omittingEmptySubsequences: true).count
        let title = trimmed.count > 60 ? String(trimmed.prefix(60)) + "…" : trimmed
        return lineCount > 1 ? title + " ⏎" : title
    }

    // MARK: 执行

    private func run(code: String? = nil) async {
        _ = UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        let command = model.command
        if await model.run(twoFactorCode: code) {
            remember(command)
        }
    }

    private var errorPresented: Binding<Bool> {
        Binding(get: { model.errorMessage != nil }, set: { if !$0 { model.errorMessage = nil } })
    }
}

// MARK: - 模型

/// admin:exec 的 results 元素与 admin:getTaskResultsByTaskId 的 TaskResult（client_info 等其余字段忽略）。
fileprivate struct ExecTaskResult: Decodable, Hashable, Sendable {
    var task_id: String?
    var client: String?
    var result: String?
    var exit_code: Int?
    var finished_at: String?
    var created_at: String?

    var isFinished: Bool {
        guard let finished_at else { return false }
        return !finished_at.isEmpty
    }
}

/// admin:exec 返回：{ task_id, clients, queued_clients, offline_clients?, completed?, timed_out?, results? }
fileprivate struct ExecResponse: Decodable {
    var task_id: String?
    var clients: [String]?
    var queued_clients: [String]?
    var offline_clients: [String]?
    var completed: Bool?
    var timed_out: Bool?
    var results: [ExecTaskResult]?
}

fileprivate enum ExecResultState: Equatable {
    case running
    case timedOut
    case stopped
    case finished(Int?)
}

@MainActor
@Observable
fileprivate final class ExecModel {
    static let timeoutOptions = [30, 60, 120, 300, 600]
    /// admin:exec 的同步等待秒数：命令很快结束时一次请求就拿到结果，较慢的交给轮询，界面可以逐个显示完成的节点。
    private static let syncWaitSeconds = 8
    /// 同步结果的单节点输出上限（主控截断并注明总长度）
    private static let maxOutputBytes = 512 * 1024

    let client: KomariClient
    let store: NodeStore

    var command = ""
    var selected: Set<String> = []
    var timeout = 60
    var expanded: Set<String> = []
    var errorMessage: String?
    var needsTwoFactor = false
    private(set) var twoFactorHint: String?
    private(set) var isRunning = false
    private(set) var isPolling = false
    private(set) var taskID: String?
    private(set) var targets: [String] = []
    private(set) var results: [String: ExecTaskResult] = [:]
    private(set) var timedOut: Set<String> = []

    @ObservationIgnored private var pollTask: Task<Void, Never>?
    @ObservationIgnored private var generation = 0

    init(client: KomariClient, store: NodeStore) {
        self.client = client
        self.store = store
    }

    var canRun: Bool {
        !isRunning && !selected.isEmpty && !command.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var finishedCount: Int {
        targets.filter { results[$0]?.isFinished == true }.count
    }

    private var allFinished: Bool {
        !targets.isEmpty && targets.allSatisfy { results[$0]?.isFinished == true }
    }

    /// 按节点列表顺序排列已选节点
    private var orderedSelection: [String] {
        let known = store.nodes.map(\.uuid).filter { selected.contains($0) }
        let extra = selected.subtracting(known).sorted()
        return known + extra
    }

    func toggle(_ uuid: String) {
        if selected.contains(uuid) {
            selected.remove(uuid)
        } else {
            selected.insert(uuid)
        }
    }

    func select(_ uuids: [String]) {
        selected.formUnion(uuids)
    }

    func deselectAll() {
        selected.removeAll()
    }

    func state(for uuid: String) -> ExecResultState {
        if let result = results[uuid], result.isFinished { return .finished(result.exit_code) }
        if timedOut.contains(uuid) { return .timedOut }
        if isRunning || isPolling { return .running }
        return .stopped
    }

    /// 下发命令；成功下发返回 true（用于记录历史）。
    func run(twoFactorCode: String?) async -> Bool {
        let clients = orderedSelection
        guard !isRunning, !clients.isEmpty, !command.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return false }
        stopPolling()
        generation += 1
        let current = generation
        isRunning = true
        defer { isRunning = false }

        targets = clients
        results = [:]
        timedOut = []
        taskID = nil
        expanded = Set(clients)
        twoFactorHint = nil

        let wait = min(timeout, ExecModel.syncWaitSeconds)
        // 与 Web 面板一致：命令原样发送，不裁剪空白
        var params: [String: Any] = [
            "command": command,
            "clients": clients,
            "wait_seconds": wait,
            "max_output_bytes": ExecModel.maxOutputBytes,
        ]
        if let twoFactorCode, !twoFactorCode.isEmpty {
            params["2fa_code"] = twoFactorCode
        }
        let deadline = Date().addingTimeInterval(TimeInterval(timeout))

        do {
            let response: ExecResponse = try await client.call("admin:exec", params, timeout: TimeInterval(wait + 25))
            guard current == generation else { return true }
            taskID = response.task_id
            apply(response.results ?? [])
            if allFinished { return true }
            guard let taskID = response.task_id, !taskID.isEmpty else {
                errorMessage = String(localized: "主控没有返回任务 ID")
                return true
            }
            startPolling(taskID: taskID, deadline: deadline, generation: current)
            return true
        } catch is CancellationError {
            targets = []
            return false
        } catch {
            targets = []
            expanded = []
            if let failure = error as? KomariError, case let .rpc(code, message) = failure, code == -32041 {
                let lower = message.lowercased()
                if lower.contains("2fa code is required") {
                    twoFactorHint = nil
                    needsTwoFactor = true
                    return false
                }
                if lower.contains("invalid 2fa code") {
                    twoFactorHint = String(localized: "验证码错误，请重新输入")
                    needsTwoFactor = true
                    return false
                }
            }
            errorMessage = error.localizedDescription
            return false
        }
    }

    func stopPolling() {
        pollTask?.cancel()
        pollTask = nil
        isPolling = false
    }

    private func apply(_ list: [ExecTaskResult]) {
        for item in list {
            guard let uuid = item.client, !uuid.isEmpty else { continue }
            results[uuid] = item
            if !targets.contains(uuid) { targets.append(uuid) }
        }
    }

    private func markTimedOut() {
        for uuid in targets where results[uuid]?.isFinished != true {
            timedOut.insert(uuid)
        }
    }

    private func startPolling(taskID: String, deadline: Date, generation current: Int) {
        isPolling = true
        pollTask = Task { [weak self] in
            var failures = 0
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(2))
                guard !Task.isCancelled, let self, self.generation == current else { return }
                do {
                    let list: [ExecTaskResult] = try await self.client.call("admin:getTaskResultsByTaskId", ["task_id": taskID], timeout: 20)
                    guard !Task.isCancelled, self.generation == current else { return }
                    failures = 0
                    self.apply(list)
                    if self.allFinished {
                        self.isPolling = false
                        return
                    }
                } catch is CancellationError {
                    return
                } catch {
                    failures += 1
                    if failures >= 3 {
                        self.errorMessage = error.localizedDescription
                        self.isPolling = false
                        return
                    }
                }
                if Date() >= deadline {
                    self.markTimedOut()
                    self.isPolling = false
                    return
                }
            }
        }
    }
}

// MARK: - 结果卡片

private struct ExecResultRow: View {
    let name: String
    let result: ExecTaskResult?
    let state: ExecResultState
    @Binding var expanded: Bool

    /// 超长输出只显示前一部分，复制按钮仍复制完整内容
    private static let displayLimit = 200_000

    var body: some View {
        DisclosureGroup(isExpanded: $expanded) {
            VStack(alignment: .leading, spacing: 8) {
                if output.isEmpty {
                    placeholder
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    ScrollView(.horizontal) {
                        Text(verbatim: displayedOutput)
                            .font(.system(.caption, design: .monospaced))
                            .textSelection(.enabled)
                            .padding(10)
                    }
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 8))
                }
                HStack {
                    if let finished = KomariDate.parse(result?.finished_at) {
                        Text(verbatim: Format.dateTime(finished))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    if !output.isEmpty {
                        Button {
                            UIPasteboard.general.string = output
                        } label: {
                            Label("复制输出", systemImage: "doc.on.doc")
                        }
                        .font(.caption)
                        .buttonStyle(.borderless)
                    }
                }
            }
            .padding(.vertical, 4)
        } label: {
            HStack(spacing: 8) {
                statusIcon
                Text(verbatim: name)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                Spacer(minLength: 8)
                statusBadge
            }
        }
    }

    private var output: String { result?.result ?? "" }

    private var displayedOutput: String {
        guard output.utf8.count > ExecResultRow.displayLimit else { return output }
        return String(output.prefix(ExecResultRow.displayLimit)) + "\n" + String(localized: "…（输出过长，仅显示前一部分，复制可获得完整内容）")
    }

    private var placeholder: Text {
        switch state {
        case .running: return Text("等待输出…")
        case .timedOut: return Text("超时未返回结果")
        case .stopped: return Text("已停止等待")
        case .finished: return Text("（无输出）")
        }
    }

    @ViewBuilder
    private var statusIcon: some View {
        switch state {
        case .running:
            ProgressView()
                .controlSize(.small)
        case .timedOut:
            Image(systemName: "clock.badge.exclamationmark")
                .foregroundStyle(.orange)
        case .stopped:
            Image(systemName: "pause.circle")
                .foregroundStyle(.secondary)
        case let .finished(code):
            if code == 0 {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            } else {
                Image(systemName: "xmark.octagon.fill")
                    .foregroundStyle(.red)
            }
        }
    }

    @ViewBuilder
    private var statusBadge: some View {
        switch state {
        case .running:
            Text("执行中")
                .font(.caption)
                .foregroundStyle(.secondary)
        case .timedOut:
            badge(Text("超时"), color: .orange)
        case .stopped:
            badge(Text("未完成"), color: .gray)
        case let .finished(code):
            if let code {
                badge(Text("退出码 \(code)"), color: code == 0 ? .green : .red)
            } else {
                badge(Text("失败"), color: .red)
            }
        }
    }

    private func badge(_ text: Text, color: Color) -> some View {
        text
            .font(.caption.weight(.semibold).monospacedDigit())
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(color.opacity(0.15), in: Capsule())
            .foregroundStyle(color)
    }
}

// MARK: - 命令输入

/// 等宽命令输入框。用 UITextView 而不是 SwiftUI TextEditor：TextEditor 无法关闭“智能标点”，
/// 输入的 " ' -- 会变成弯引号、破折号，shell 会把它们当作普通字符，命令随之出错。
private struct ExecCommandTextView: UIViewRepresentable {
    @Binding var text: String

    func makeCoordinator() -> Coordinator {
        Coordinator(text: $text)
    }

    func makeUIView(context: Context) -> UITextView {
        let view = UITextView()
        view.delegate = context.coordinator
        view.font = UIFontMetrics(forTextStyle: .callout).scaledFont(for: UIFont.monospacedSystemFont(ofSize: 15, weight: .regular))
        view.adjustsFontForContentSizeCategory = true
        view.autocorrectionType = .no
        view.autocapitalizationType = .none
        view.spellCheckingType = .no
        view.smartQuotesType = .no
        view.smartDashesType = .no
        view.smartInsertDeleteType = .no
        view.backgroundColor = .clear
        view.textContainerInset = UIEdgeInsets(top: 8, left: 0, bottom: 8, right: 0)
        view.text = text
        return view
    }

    func updateUIView(_ view: UITextView, context: Context) {
        context.coordinator.text = $text
        if view.text != text {
            view.text = text
        }
    }

    final class Coordinator: NSObject, UITextViewDelegate {
        var text: Binding<String>

        init(text: Binding<String>) {
            self.text = text
        }

        func textViewDidChange(_ textView: UITextView) {
            text.wrappedValue = textView.text ?? ""
        }
    }
}
