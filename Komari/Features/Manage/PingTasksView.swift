import SwiftUI

/// 延迟监测任务（对应网页 /admin/ping）：admin:getAllPingTasks 列表、拖拽排序（admin:orderPingTask）、
/// 添加 / 编辑（admin:addPingTask / admin:editPingTask）、删除（admin:deletePingTask）。
struct PingTasksView: View {
    let client: KomariClient
    let store: NodeStore

    @State private var model: PingTasksModel
    @State private var editing: PingTasksEditTarget?
    @State private var deleting: PingTasksRecord?

    init(client: KomariClient, store: NodeStore) {
        self.client = client
        self.store = store
        _model = State(initialValue: PingTasksModel(client: client))
    }

    var body: some View {
        List {
            if let error = model.error {
                Section { ErrorBanner(message: error) }
            }
            Section {
                ForEach(model.tasks) { task in
                    row(task)
                }
                .onMove(perform: move)
            } footer: {
                if !model.tasks.isEmpty {
                    Text("点「编辑」后拖动可调整排序。")
                }
            }
        }
        .overlay {
            if model.tasks.isEmpty {
                if model.isLoading {
                    ProgressView()
                } else if model.error == nil {
                    ContentUnavailableView {
                        Label("暂无延迟监测任务", systemImage: "waveform.path.ecg")
                    } description: {
                        Text("点击右上角的“+”添加 ICMP、TCP 或 HTTP 监测。")
                    }
                }
            }
        }
        .navigationTitle("延迟监测")
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                EditButton()
                Button {
                    editing = PingTasksEditTarget(task: nil)
                } label: {
                    Label("添加", systemImage: "plus")
                }
            }
        }
        .refreshable { await model.load() }
        .task {
            if model.tasks.isEmpty { await model.load() }
        }
        .sheet(item: $editing) { target in
            PingTasksEditSheet(task: target.task, store: store) { form in
                try await model.save(form, id: target.task?.id)
            }
        }
        .alert("删除任务", isPresented: deleteBinding, presenting: deleting) { task in
            Button("删除", role: .destructive) { Task { await model.delete(task.id) } }
            Button("取消", role: .cancel) {}
        } message: { task in
            Text("确定删除「\(task.name ?? "")」？对应的延迟记录将不再更新。")
        }
    }

    private func row(_ task: PingTasksRecord) -> some View {
        Button {
            editing = PingTasksEditTarget(task: task)
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(verbatim: task.name ?? "")
                        .font(.body.weight(.medium))
                        .lineLimit(1)
                    Text(verbatim: (task.type ?? "icmp").uppercased())
                        .font(.caption2.weight(.semibold).monospaced())
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(Color.accentColor.opacity(0.12), in: Capsule())
                        .foregroundStyle(Color.accentColor)
                    if task.default_on == true {
                        Text("默认开启")
                            .font(.caption2)
                            .foregroundStyle(.green)
                    }
                    Spacer(minLength: 4)
                    Text("\(task.interval ?? 0) 秒")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                Text(verbatim: task.target ?? "")
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                clientsSummary(task)
            }
            .foregroundStyle(.primary)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button {
                deleting = task
            } label: {
                Label("删除", systemImage: "trash")
            }
            .tint(.red)
        }
        .contextMenu {
            Button { editing = PingTasksEditTarget(task: task) } label: { Label("编辑", systemImage: "pencil") }
            Button(role: .destructive) { deleting = task } label: { Label("删除", systemImage: "trash") }
        }
    }

    /// 与网页一致：只统计仍存在的节点
    @ViewBuilder
    private func clientsSummary(_ task: PingTasksRecord) -> some View {
        let names = (task.clients ?? []).compactMap { uuid in store.node(uuid)?.displayName }
        if names.isEmpty {
            Text("未分配服务器")
                .font(.caption)
                .foregroundStyle(.secondary)
        } else {
            HStack(spacing: 4) {
                Text("\(names.count) 台服务器")
                Text(verbatim: "· " + names.joined(separator: ", "))
                    .lineLimit(1)
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
    }

    private var deleteBinding: Binding<Bool> {
        Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } })
    }

    private func move(_ source: IndexSet, _ destination: Int) {
        model.move(from: source, to: destination)
    }
}

private struct PingTasksEditTarget: Identifiable {
    let task: PingTasksRecord?
    let id = UUID()
}

/// admin:getAllPingTasks 返回的 models.PingTask
private struct PingTasksRecord: Decodable, Identifiable, Hashable {
    var id: Int
    var weight: Int?
    var name: String?
    var clients: [String]?
    var default_on: Bool?
    var type: String?
    var target: String?
    var interval: Int?
}

/// 表单字段与网页 pingTask.tsx / TaskRow.tsx 相同
private struct PingTasksForm {
    var name = ""
    var type = "icmp"
    var target = ""
    var interval = "60"
    var defaultOn = false
    var clients: [String] = []
}

// MARK: - 模型

@MainActor
@Observable
private final class PingTasksModel {
    let client: KomariClient
    var tasks: [PingTasksRecord] = []
    var isLoading = false
    var error: String?

    init(client: KomariClient) {
        self.client = client
    }

    func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            // 主控按 weight、id 升序返回
            do {
                tasks = try await client.call("admin:getAllPingTasks", nil, as: [PingTasksRecord].self)
            } catch KomariError.decoding(let message) where message == "empty result" {
                tasks = [] // 没有任务时主控可能返回 null
            }
            error = nil
        } catch is CancellationError {
        } catch {
            self.error = error.localizedDescription
        }
    }

    /// 新建：admin:addPingTask { name, type, target, default_on, clients, interval }
    /// 编辑：admin:editPingTask { tasks: [{ id, name, type, target, default_on, clients, interval }] }
    func save(_ form: PingTasksForm, id: Int?) async throws {
        var fields: [String: Any] = [
            "name": form.name,
            "type": form.type,
            "target": form.target,
            "default_on": form.defaultOn,
            "clients": form.clients,
            "interval": Int(form.interval.trimmingCharacters(in: .whitespaces)) ?? 60,
        ]
        if let id {
            fields["id"] = id
            try await client.callJSON("admin:editPingTask", ["tasks": [fields]])
        } else {
            try await client.callJSON("admin:addPingTask", fields)
        }
        await load()
    }

    /// admin:deletePingTask { id: [id] }
    func delete(_ id: Int) async {
        do {
            try await client.callJSON("admin:deletePingTask", ["id": [id]])
            tasks.removeAll { $0.id == id }
            error = nil
        } catch {
            self.error = error.localizedDescription
        }
    }

    /// 与网页一致：{ "<id>": 序号 }，失败时恢复原顺序
    func move(from source: IndexSet, to destination: Int) {
        let previous = tasks
        tasks.move(fromOffsets: source, toOffset: destination)
        var order: [String: Any] = [:]
        for (index, task) in tasks.enumerated() {
            order[String(task.id)] = index
        }
        Task {
            do {
                try await client.callJSON("admin:orderPingTask", order)
                error = nil
            } catch {
                tasks = previous
                self.error = String(localized: "排序保存失败：\(error.localizedDescription)")
                await load()
            }
        }
    }
}

// MARK: - 添加 / 编辑

private struct PingTasksEditSheet: View {
    let task: PingTasksRecord?
    let store: NodeStore
    let onSave: (PingTasksForm) async throws -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var form: PingTasksForm
    @State private var saving = false
    @State private var error: String?

    init(task: PingTasksRecord?, store: NodeStore, onSave: @escaping (PingTasksForm) async throws -> Void) {
        self.task = task
        self.store = store
        self.onSave = onSave
        var initial = PingTasksForm()
        if let task {
            initial.name = task.name ?? ""
            initial.type = task.type ?? "icmp"
            initial.target = task.target ?? ""
            initial.interval = String(task.interval ?? 60)
            initial.defaultOn = task.default_on ?? false
            // 与网页一致：编辑时去掉已删除的节点
            let known = Set(store.nodes.map(\.uuid))
            let original = task.clients ?? []
            initial.clients = known.isEmpty ? original : original.filter { known.contains($0) }
        }
        _form = State(initialValue: initial)
    }

    var body: some View {
        NavigationStack {
            Form {
                if let error {
                    Section { ErrorBanner(message: error) }
                }
                Section {
                    LabeledContent("名称") {
                        TextField("名称", text: $form.name)
                            .multilineTextAlignment(.trailing)
                    }
                    Picker("类型", selection: $form.type) {
                        Text(verbatim: "ICMP").tag("icmp")
                        Text(verbatim: "TCP").tag("tcp")
                        Text(verbatim: "HTTP").tag("http")
                    }
                    .pickerStyle(.segmented)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("目标")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        TextField(placeholder, text: $form.target)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .keyboardType(.URL)
                            .font(.system(.body, design: .monospaced))
                    }
                    LabeledContent("间隔（秒）") {
                        TextField("60", text: $form.interval)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                    }
                }
                Section {
                    NavigationLink {
                        PingTasksClientPicker(store: store, selection: $form.clients)
                    } label: {
                        HStack {
                            Text("服务器")
                            Spacer()
                            Text("已选 \(form.clients.count) / 共 \(store.nodes.count)")
                                .foregroundStyle(.secondary)
                        }
                    }
                    Toggle("默认开启", isOn: $form.defaultOn)
                } footer: {
                    Text("开启后，新加入的服务器会自动启用此监测；已存在的服务器不受影响。")
                }
            }
            .navigationTitle(task == nil ? "添加" : "编辑")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if saving {
                        ProgressView()
                    } else {
                        Button(task == nil ? "添加" : "保存") { Task { await save() } }
                            .disabled(!isValid)
                    }
                }
            }
            .interactiveDismissDisabled(saving)
        }
    }

    private var placeholder: String {
        switch form.type {
        case "tcp": return "1.1.1.1:80"
        case "http": return "https://1.1.1.1"
        default: return "1.1.1.1"
        }
    }

    private var isValid: Bool {
        !form.name.trimmingCharacters(in: .whitespaces).isEmpty
            && !form.target.trimmingCharacters(in: .whitespaces).isEmpty
            && (Int(form.interval.trimmingCharacters(in: .whitespaces)) ?? 0) > 0
    }

    private func save() async {
        guard isValid else {
            error = String(localized: "名称、目标和间隔为必填项，间隔须为正整数")
            return
        }
        error = nil
        saving = true
        defer { saving = false }
        do {
            try await onSave(form)
            dismiss()
        } catch {
            self.error = error.localizedDescription
        }
    }
}

/// 多选节点（对应网页 NodeSelectorDialog）
private struct PingTasksClientPicker: View {
    let store: NodeStore
    @Binding var selection: [String]
    @State private var search = ""

    var body: some View {
        List {
            Section {
                ForEach(filtered) { node in
                    Button {
                        toggle(node.uuid)
                    } label: {
                        HStack(spacing: 8) {
                            OnlineDot(online: store.status(for: node.uuid)?.isOnline ?? false)
                            if let region = node.region, !region.isEmpty {
                                Text(verbatim: region)
                            }
                            Text(verbatim: node.displayName)
                                .foregroundStyle(.primary)
                            if let group = node.group, !group.isEmpty {
                                Text(verbatim: group)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if selection.contains(node.uuid) {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(Color.accentColor)
                                    .fontWeight(.semibold)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            } header: {
                Text("已选 \(selection.count) / 共 \(store.nodes.count)")
            }
        }
        .searchable(text: $search)
        .navigationTitle("选择服务器")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button("全选") { selectAll() }
                    Button("全不选") { selection = [] }
                    Button("反选") { invert() }
                } label: {
                    Image(systemName: "checklist")
                }
            }
        }
    }

    private var filtered: [Node] {
        let query = search.trimmingCharacters(in: .whitespaces).lowercased()
        guard !query.isEmpty else { return store.nodes }
        return store.nodes.filter { node in
            [node.name, node.region, node.group, node.uuid]
                .compactMap { $0?.lowercased() }
                .contains { $0.contains(query) }
        }
    }

    private func toggle(_ uuid: String) {
        if let index = selection.firstIndex(of: uuid) {
            selection.remove(at: index)
        } else {
            selection.append(uuid)
        }
    }

    private func selectAll() {
        var next = selection
        for node in filtered where !next.contains(node.uuid) {
            next.append(node.uuid)
        }
        selection = next
    }

    private func invert() {
        let current = Set(selection)
        let visible = Set(filtered.map(\.uuid))
        var next = selection.filter { !visible.contains($0) }
        for node in filtered where !current.contains(node.uuid) {
            next.append(node.uuid)
        }
        selection = next
    }
}
