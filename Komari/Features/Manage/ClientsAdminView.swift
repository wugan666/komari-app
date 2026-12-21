import SwiftUI
import UIKit

/// 节点管理（对应网页 /admin/servers）：admin:listClients 列表、拖拽排序（admin:orderClients）、
/// 添加（admin:addClient）、编辑信息与账单（admin:editClient）、删除（admin:removeClient）、
/// 复制 Token（admin:getClientToken）与一键部署指令。
struct ClientsAdminView: View {
    let client: KomariClient
    let store: NodeStore

    @State private var model: ClientsAdminModel
    @State private var search = ""
    @State private var showAdd = false
    @State private var newName = ""
    @State private var editing: Node?
    @State private var deleting: Node?
    @State private var install: ClientsAdminInstallTarget?
    @State private var trafficNode: Node?
    @State private var routeNode: Node?
    @State private var notice: String?

    init(client: KomariClient, store: NodeStore) {
        self.client = client
        self.store = store
        _model = State(initialValue: ClientsAdminModel(client: client))
    }

    var body: some View {
        List {
            if let error = model.error {
                Section { ErrorBanner(message: error) }
            }
            Section {
                ForEach(filtered) { node in
                    row(node)
                }
                .onMove(perform: search.isEmpty ? move : nil)
            } footer: {
                if !model.clients.isEmpty {
                    Text("共 \(model.clients.count) 个节点。点「编辑」后拖动可调整排序。")
                }
            }
        }
        .overlay {
            if model.clients.isEmpty {
                if model.isLoading {
                    ProgressView()
                } else if model.error == nil {
                    ContentUnavailableView {
                        Label("还没有任何服务器", systemImage: "server.rack")
                    } description: {
                        Text("点击右上角的“添加节点”开始。")
                    }
                }
            }
        }
        .overlay(alignment: .bottom) {
            if let notice {
                Text(verbatim: notice)
                    .font(.footnote.weight(.medium))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(.regularMaterial, in: Capsule())
                    .padding(.bottom, 16)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.2), value: notice)
        .navigationTitle("节点管理")
        .searchable(text: $search, prompt: Text("搜索名称、IP 或分组"))
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                EditButton()
                Button {
                    newName = ""
                    showAdd = true
                } label: {
                    Label("添加节点", systemImage: "plus")
                }
            }
        }
        .refreshable { await model.load() }
        .task {
            if model.clients.isEmpty { await model.load() }
        }
        .task(id: notice) {
            guard notice != nil else { return }
            try? await Task.sleep(for: .seconds(1.8))
            if !Task.isCancelled { notice = nil }
        }
        .alert("添加节点", isPresented: $showAdd) {
            TextField("名称 (可选)", text: $newName)
            Button("添加") { Task { await addClient() } }
            Button("取消", role: .cancel) {}
        } message: {
            Text("创建后会显示 Token 与一键部署指令。")
        }
        .alert("删除节点", isPresented: deleteBinding, presenting: deleting) { node in
            Button("确认删除", role: .destructive) { Task { await remove(node) } }
            Button("取消", role: .cancel) {}
        } message: { node in
            Text("确定删除「\(node.displayName)」？节点的监控数据与流量记录会一并删除，这个操作将无法恢复！")
        }
        .sheet(item: $editing) { node in
            ClientsAdminEditSheet(node: node) { payload in
                try await model.save(payload, store: store)
            }
        }
        .sheet(item: $install) { target in
            ClientInstallCommandSheet(client: client, nodeName: target.name, token: target.token, showsToken: target.isNew)
        }
        .sheet(item: $trafficNode) { node in
            NavigationStack {
                TrafficView(client: client, node: node)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("完成") { trafficNode = nil }
                        }
                    }
            }
        }
        .sheet(item: $routeNode) { node in
            NavigationStack {
                ReturnRouteView(client: client, node: node)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("完成") { routeNode = nil }
                        }
                    }
            }
        }
    }

    // MARK: - 行

    private func row(_ node: Node) -> some View {
        HStack(spacing: 8) {
            Button {
                editing = node
            } label: {
                HStack(spacing: 10) {
                    OnlineDot(online: store.status(for: node.uuid)?.isOnline ?? false)
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 4) {
                            if let region = node.region, !region.isEmpty {
                                Text(verbatim: region)
                            }
                            Text(verbatim: node.displayName)
                                .font(.body.weight(.medium))
                                .lineLimit(1)
                            if node.hidden == true {
                                Image(systemName: "eye.slash")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .accessibilityLabel(Text("隐藏节点"))
                            }
                        }
                        HStack(spacing: 6) {
                            if let group = node.group, !group.isEmpty {
                                Text(verbatim: group)
                                    .font(.caption2.weight(.medium))
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 1)
                                    .background(Color.accentColor.opacity(0.12), in: Capsule())
                                    .foregroundStyle(Color.accentColor)
                            }
                            Text(verbatim: ClientsAdminView.versionText(node))
                                .font(.caption.monospaced())
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Menu {
                actions(node)
            } label: {
                Image(systemName: "ellipsis.circle")
                    .font(.title3)
                    .frame(width: 34, height: 34)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.borderless)
            .accessibilityLabel(Text("更多操作"))
        }
        .contextMenu { actions(node) }
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button {
                deleting = node
            } label: {
                Label("删除", systemImage: "trash")
            }
            .tint(.red)
        }
        .swipeActions(edge: .leading) {
            Button {
                editing = node
            } label: {
                Label("编辑", systemImage: "pencil")
            }
            .tint(.accentColor)
        }
    }

    @ViewBuilder
    private func actions(_ node: Node) -> some View {
        Button { editing = node } label: { Label("编辑信息", systemImage: "pencil") }
        Button { Task { await copyToken(node) } } label: { Label("复制 Token", systemImage: "key") }
        Button { Task { await showInstall(node) } } label: { Label("一键部署指令", systemImage: "terminal") }
        Button { trafficNode = node } label: { Label("流量管理", systemImage: "chart.bar.xaxis") }
        Button { routeNode = node } label: { Label("三网回程", systemImage: "point.3.connected.trianglepath.dotted") }
        Divider()
        Button(role: .destructive) { deleting = node } label: { Label("删除", systemImage: "trash") }
    }

    private static func versionText(_ node: Node) -> String {
        let version = (node.version ?? "").trimmingCharacters(in: .whitespaces)
        return version.isEmpty ? "–" : version
    }

    // MARK: - 数据

    private var filtered: [Node] {
        let query = search.trimmingCharacters(in: .whitespaces).lowercased()
        guard !query.isEmpty else { return model.clients }
        return model.clients.filter { node in
            [node.name, node.region, node.group, node.ipv4, node.ipv6, node.uuid, node.tags]
                .compactMap { $0?.lowercased() }
                .contains { $0.contains(query) }
        }
    }

    private var deleteBinding: Binding<Bool> {
        Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } })
    }

    private func move(_ source: IndexSet, _ destination: Int) {
        model.move(from: source, to: destination, store: store)
    }

    private func addClient() async {
        let name = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        do {
            install = try await model.add(name: name, store: store)
        } catch {
            model.error = error.localizedDescription
        }
    }

    private func remove(_ node: Node) async {
        do {
            try await model.remove(node.uuid, store: store)
            notice = String(localized: "已删除 \(node.displayName)")
        } catch {
            model.error = error.localizedDescription
        }
    }

    private func copyToken(_ node: Node) async {
        do {
            let token = try await model.token(node.uuid)
            UIPasteboard.general.string = token
            notice = String(localized: "已复制 Token")
        } catch {
            model.error = error.localizedDescription
        }
    }

    private func showInstall(_ node: Node) async {
        do {
            let token = try await model.token(node.uuid)
            install = ClientsAdminInstallTarget(uuid: node.uuid, name: node.displayName, token: token, isNew: false)
        } catch {
            model.error = error.localizedDescription
        }
    }
}

private struct ClientsAdminInstallTarget: Identifiable {
    let uuid: String
    let name: String
    let token: String
    let isNew: Bool
    var id: String { uuid }
}

// MARK: - 模型

@MainActor
@Observable
private final class ClientsAdminModel {
    let client: KomariClient
    var clients: [Node] = []
    var isLoading = false
    var error: String?

    init(client: KomariClient) {
        self.client = client
    }

    func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            var list: [Node] = []
            do {
                list = try await client.call("admin:listClients", nil, as: [Node].self)
            } catch KomariError.decoding(let message) where message == "empty result" {
                list = [] // 没有节点时主控可能返回 null
            }
            // 按 weight 升序（拖拽排序写入的就是 weight），同 weight 保持主控返回的顺序
            clients = list.enumerated()
                .sorted { ($0.element.weight ?? 0, $0.offset) < ($1.element.weight ?? 0, $1.offset) }
                .map(\.element)
            error = nil
        } catch is CancellationError {
        } catch {
            self.error = error.localizedDescription
        }
    }

    /// admin:addClient { name } → { uuid, token }
    func add(name: String, store: NodeStore) async throws -> ClientsAdminInstallTarget {
        let created: ClientsAdminCreated = try await client.call("admin:addClient", ["name": name])
        await load()
        await store.refresh(forceNodes: true)
        let display = name.isEmpty ? "client_" + String(created.uuid.prefix(8)) : name
        return ClientsAdminInstallTarget(uuid: created.uuid, name: display, token: created.token, isNew: true)
    }

    /// 与网页一致：{ uuid: 序号 }，序号为拖拽后的位置
    func move(from source: IndexSet, to destination: Int, store: NodeStore) {
        clients.move(fromOffsets: source, toOffset: destination)
        var order: [String: Any] = [:]
        for (index, node) in clients.enumerated() {
            order[node.uuid] = index
            clients[index].weight = index
        }
        Task {
            do {
                try await client.callJSON("admin:orderClients", order)
                await store.refresh(forceNodes: true)
            } catch {
                self.error = String(localized: "排序保存失败：\(error.localizedDescription)")
                await load()
            }
        }
    }

    /// admin:editClient：payload 含 uuid 与要修改的字段
    func save(_ payload: [String: Any], store: NodeStore) async throws {
        try await client.callJSON("admin:editClient", payload)
        await load()
        await store.refresh(forceNodes: true)
    }

    func remove(_ uuid: String, store: NodeStore) async throws {
        try await client.callJSON("admin:removeClient", ["uuid": uuid])
        clients.removeAll { $0.uuid == uuid }
        await store.refresh(forceNodes: true)
    }

    /// admin:getClientToken { uuid } → { token }
    func token(_ uuid: String) async throws -> String {
        let result: ClientsAdminToken = try await client.call("admin:getClientToken", ["uuid": uuid])
        return result.token
    }
}

private struct ClientsAdminCreated: Decodable {
    var uuid: String
    var token: String
}

private struct ClientsAdminToken: Decodable {
    var token: String
}

// MARK: - 编辑信息 + 账单

/// 合并网页 EditButton.tsx（名称 / 分组 / 标签 / 私有备注 / 公开备注 / 隐藏）
/// 与 BillingButton.tsx（价格 / 货币 / 计费周期 / 到期时间 / 自动续费）的字段，键名相同。
private struct ClientsAdminEditSheet: View {
    let node: Node
    let onSave: ([String: Any]) async throws -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var group: String
    @State private var tags: String
    @State private var remark: String
    @State private var publicRemark: String
    @State private var hidden: Bool
    @State private var price: String
    @State private var currency: String
    @State private var cycle: Int
    @State private var customCycle: String
    @State private var hasExpiry: Bool
    @State private var expiry: Date
    @State private var autoRenewal: Bool
    @State private var saving = false
    @State private var error: String?
    private let originalExpiry: Date?

    private static let customCycleTag = 0
    private static let currencies = ["¥", "$", "€", "£", "₽", "₣", "₹", "₫", "฿"]

    private struct Preset {
        let days: Int
        let title: LocalizedStringKey
    }

    private static var presets: [Preset] {
        [
            Preset(days: 30, title: "月付（30 天）"),
            Preset(days: 92, title: "季付（92 天）"),
            Preset(days: 184, title: "半年付（184 天）"),
            Preset(days: 365, title: "年付（365 天）"),
            Preset(days: 730, title: "两年付（730 天）"),
            Preset(days: 1095, title: "三年付（1095 天）"),
            Preset(days: 1825, title: "五年付（1825 天）"),
            Preset(days: -1, title: "一次性"),
        ]
    }

    init(node: Node, onSave: @escaping ([String: Any]) async throws -> Void) {
        self.node = node
        self.onSave = onSave
        _name = State(initialValue: node.name ?? "")
        _group = State(initialValue: node.group ?? "")
        _tags = State(initialValue: node.tags ?? "")
        _remark = State(initialValue: node.remark ?? "")
        _publicRemark = State(initialValue: node.public_remark ?? "")
        _hidden = State(initialValue: node.hidden ?? false)
        _price = State(initialValue: ClientsAdminEditSheet.jsNumber(node.price ?? 0))
        let currencyValue = node.currency ?? ""
        _currency = State(initialValue: currencyValue.isEmpty ? "$" : currencyValue)
        let billing = node.billing_cycle ?? 0
        if ClientsAdminEditSheet.presets.contains(where: { $0.days == billing }) {
            _cycle = State(initialValue: billing)
            _customCycle = State(initialValue: "")
        } else {
            _cycle = State(initialValue: ClientsAdminEditSheet.customCycleTag)
            _customCycle = State(initialValue: billing == 0 ? "" : String(billing))
        }
        let original = KomariDate.parse(node.expired_at)
        originalExpiry = original
        _hasExpiry = State(initialValue: original != nil)
        let fallback = Calendar(identifier: .gregorian).date(byAdding: .month, value: 1, to: Date()) ?? Date()
        _expiry = State(initialValue: original.map(ClientsAdminEditSheet.pickerDate(fromUTC:)) ?? fallback)
        _autoRenewal = State(initialValue: node.auto_renewal ?? false)
    }

    var body: some View {
        NavigationStack {
            Form {
                if let error {
                    Section { ErrorBanner(message: error) }
                }
                Section("基本信息") {
                    LabeledContent("名称") {
                        TextField("请输入名称", text: $name)
                            .multilineTextAlignment(.trailing)
                    }
                    LabeledContent("分组") {
                        TextField("分组", text: $group)
                            .multilineTextAlignment(.trailing)
                    }
                    LabeledContent("标签") {
                        TextField("标签", text: $tags)
                            .multilineTextAlignment(.trailing)
                            .textInputAutocapitalization(.never)
                    }
                }
                Section {
                    Toggle("隐藏节点", isOn: $hidden)
                } footer: {
                    Text("多个标签用“;”分隔，可在标签末尾加 <color> 指定颜色，如 1Gbps<green>。隐藏节点在未登录时不显示。")
                }
                Section("私有备注") {
                    TextField("请输入私有备注", text: $remark, axis: .vertical)
                        .lineLimit(2...6)
                }
                Section("公开备注") {
                    TextField("请输入公开备注", text: $publicRemark, axis: .vertical)
                        .lineLimit(2...6)
                }
                Section {
                    LabeledContent("价格") {
                        TextField("0", text: $price)
                            .keyboardType(.numbersAndPunctuation)
                            .multilineTextAlignment(.trailing)
                    }
                    LabeledContent("货币") {
                        HStack(spacing: 6) {
                            TextField("$", text: $currency)
                                .multilineTextAlignment(.trailing)
                            Menu {
                                ForEach(ClientsAdminEditSheet.currencies, id: \.self) { symbol in
                                    Button { currency = symbol } label: { Text(verbatim: symbol) }
                                }
                            } label: {
                                Image(systemName: "chevron.up.chevron.down")
                            }
                        }
                    }
                    Picker("计费周期", selection: $cycle) {
                        ForEach(ClientsAdminEditSheet.presets, id: \.days) { preset in
                            Text(preset.title).tag(preset.days)
                        }
                        Text("自定义天数").tag(ClientsAdminEditSheet.customCycleTag)
                    }
                    if cycle == ClientsAdminEditSheet.customCycleTag {
                        LabeledContent("天数") {
                            TextField("30", text: $customCycle)
                                .keyboardType(.numbersAndPunctuation)
                                .multilineTextAlignment(.trailing)
                        }
                    }
                } header: {
                    Text("账单")
                } footer: {
                    Text("价格填 0 不显示，-1 表示免费。计费周期接近预设值时按日历周期续费，其他天数严格按天续费，-1 表示一次性付费。")
                }
                Section {
                    Toggle("设置到期时间", isOn: $hasExpiry.animation())
                    if hasExpiry {
                        DatePicker("到期时间", selection: $expiry, displayedComponents: .date)
                        Button("设置为长期") {
                            var calendar = Calendar(identifier: .gregorian)
                            calendar.timeZone = .current
                            expiry = calendar.date(byAdding: .year, value: 200, to: Date()) ?? expiry
                        }
                    }
                    Toggle("自动续费", isOn: $autoRenewal)
                } footer: {
                    Text("开启自动续费后，如果服务器过期且当前在线，Komari 将自动把到期时间顺延一个计费周期。")
                }
            }
            .navigationTitle("编辑信息")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if saving {
                        ProgressView()
                    } else {
                        Button("保存") { Task { await save() } }
                    }
                }
            }
            .interactiveDismissDisabled(saving)
        }
    }

    private func save() async {
        let priceText = price.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let priceValue = Double(priceText.isEmpty ? "0" : priceText), priceValue.isFinite, priceValue >= 0 || priceValue == -1 else {
            error = String(localized: "价格无效")
            return
        }
        var billingCycle = cycle
        if cycle == ClientsAdminEditSheet.customCycleTag {
            let text = customCycle.trimmingCharacters(in: .whitespacesAndNewlines)
            if text.isEmpty {
                billingCycle = 30
            } else if let value = Int(text) {
                billingCycle = value
            } else {
                error = String(localized: "计费周期无效")
                return
            }
        }
        let currencyText = currency.trimmingCharacters(in: .whitespacesAndNewlines)
        var payload: [String: Any] = [
            "uuid": node.uuid,
            "name": name,
            "remark": remark,
            "public_remark": publicRemark,
            "group": group,
            "tags": tags,
            "hidden": hidden,
            "price": priceValue,
            "billing_cycle": billingCycle,
            "currency": currencyText.isEmpty ? "$" : currencyText,
            "auto_renewal": autoRenewal,
        ]
        if let expiredAt = expiredAtPayload() {
            payload["expired_at"] = expiredAt
        }
        error = nil
        saving = true
        defer { saving = false }
        do {
            try await onSave(payload)
            dismiss()
        } catch {
            self.error = error.localizedDescription
        }
    }

    /// billingExpiry.ts：日期未变时不提交（保留原有时分秒）；改了日期沿用原有 UTC 时分秒，否则取 00:00:00Z；
    /// 关闭到期时间提交 null。返回 nil 表示不修改。
    private func expiredAtPayload() -> Any? {
        guard hasExpiry else {
            if originalExpiry == nil { return nil }
            return NSNull()
        }
        var local = Calendar(identifier: .gregorian)
        local.timeZone = .current
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC") ?? TimeZone(secondsFromGMT: 0)!
        let picked = local.dateComponents([.year, .month, .day], from: expiry)
        var components = DateComponents()
        components.year = picked.year
        components.month = picked.month
        components.day = picked.day
        if let originalExpiry {
            let original = utc.dateComponents([.year, .month, .day, .hour, .minute, .second, .nanosecond], from: originalExpiry)
            if original.year == picked.year && original.month == picked.month && original.day == picked.day {
                return nil
            }
            components.hour = original.hour
            components.minute = original.minute
            components.second = original.second
            components.nanosecond = original.nanosecond
        } else {
            components.hour = 0
            components.minute = 0
            components.second = 0
        }
        guard let date = utc.date(from: components) else { return nil }
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.string(from: date)
    }

    /// 网页的日期输入显示的是 UTC 日期；把它换成本地时区同一天的中午，供 DatePicker 显示
    private static func pickerDate(fromUTC date: Date) -> Date {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC") ?? TimeZone(secondsFromGMT: 0)!
        var local = Calendar(identifier: .gregorian)
        local.timeZone = .current
        let parts = utc.dateComponents([.year, .month, .day], from: date)
        var components = DateComponents()
        components.year = parts.year
        components.month = parts.month
        components.day = parts.day
        components.hour = 12
        return local.date(from: components) ?? date
    }

    private static func jsNumber(_ value: Double) -> String {
        guard value.isFinite else { return "0" }
        if value == value.rounded(), abs(value) < 1e15 { return String(Int64(value)) }
        return String(value)
    }
}
