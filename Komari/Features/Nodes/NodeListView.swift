import SwiftUI

enum NodeSort: String, CaseIterable, Identifiable {
    case weight, name, cpu, ram, network, expiry

    var id: String { rawValue }

    var title: String {
        switch self {
        case .weight: return String(localized: "默认")
        case .name: return String(localized: "名称")
        case .cpu: return String(localized: "CPU")
        case .ram: return String(localized: "内存")
        case .network: return String(localized: "网速")
        case .expiry: return String(localized: "到期时间")
        }
    }
}

struct NodeListView: View {
    let store: NodeStore
    @Binding var selection: String?
    @Environment(AppModel.self) private var model
    @State private var search = ""
    @AppStorage("nodes.group") private var group = ""
    @AppStorage("nodes.sort") private var sort = NodeSort.weight.rawValue
    @AppStorage("nodes.onlineFirst") private var onlineFirst = true

    var body: some View {
        List(selection: $selection) {
            Section {
                SummaryHeader(store: store)
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                if let error = store.error {
                    ErrorBanner(message: error)
                }
            }
            Section {
                ForEach(filteredNodes) { node in
                    NodeCard(node: node, status: store.status(for: node.uuid))
                        .tag(node.uuid)
                        .listRowInsets(EdgeInsets(top: 6, leading: 12, bottom: 6, trailing: 12))
                }
            }
        }
        .listStyle(.insetGrouped)
        .overlay {
            if store.isLoading && store.nodes.isEmpty {
                ProgressView()
            } else if !store.isLoading && filteredNodes.isEmpty {
                if search.isEmpty {
                    ContentUnavailableView("暂无节点", systemImage: "server.rack")
                } else {
                    ContentUnavailableView.search(text: search)
                }
            }
        }
        .searchable(text: $search, prompt: Text("搜索名称、地区、标签"))
        .refreshable { await store.refresh(forceNodes: true) }
        .navigationTitle(model.selected?.displayName ?? "Komari")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) { filterMenu }
            ToolbarItem(placement: .topBarLeading) { instanceMenu }
        }
    }

    private var filterMenu: some View {
        Menu {
            if !store.groups.isEmpty {
                Picker(selection: $group) {
                    Text("全部分组").tag("")
                    ForEach(store.groups, id: \.self) { Text(verbatim: $0).tag($0) }
                } label: {
                    Label("分组", systemImage: "folder")
                }
            }
            Picker(selection: $sort) {
                ForEach(NodeSort.allCases) { Text($0.title).tag($0.rawValue) }
            } label: {
                Label("排序", systemImage: "arrow.up.arrow.down")
            }
            Toggle("在线优先", isOn: $onlineFirst)
        } label: {
            Image(systemName: group.isEmpty ? "line.3.horizontal.decrease.circle" : "line.3.horizontal.decrease.circle.fill")
        }
    }

    private var instanceMenu: some View {
        Menu {
            ForEach(model.instances) { instance in
                Button {
                    model.select(instance)
                } label: {
                    if instance.id == model.selectedID {
                        Label(instance.displayName, systemImage: "checkmark")
                    } else {
                        Text(verbatim: instance.displayName)
                    }
                }
            }
        } label: {
            Image(systemName: "rectangle.stack")
        }
        .disabled(model.instances.count < 2)
    }

    private var filteredNodes: [Node] {
        var list = store.nodes
        if !group.isEmpty { list = list.filter { $0.group == group } }
        let query = search.trimmingCharacters(in: .whitespaces).lowercased()
        if !query.isEmpty {
            list = list.filter { node in
                [node.name, node.region, node.tags, node.group, node.os, node.public_remark]
                    .compactMap { $0?.lowercased() }
                    .contains { $0.contains(query) }
            }
        }
        let status = store.status
        switch NodeSort(rawValue: sort) ?? .weight {
        case .weight: break
        case .name: list.sort { $0.displayName.localizedStandardCompare($1.displayName) == .orderedAscending }
        case .cpu: list.sort { (status[$0.uuid]?.cpu ?? -1) > (status[$1.uuid]?.cpu ?? -1) }
        case .ram: list.sort { (status[$0.uuid]?.ramFraction ?? -1) > (status[$1.uuid]?.ramFraction ?? -1) }
        case .network:
            func speed(_ node: Node) -> Double {
                guard let item = status[node.uuid] else { return 0 }
                let down: Double = item.net_in ?? 0
                let up: Double = item.net_out ?? 0
                return down + up
            }
            list.sort { speed($0) > speed($1) }
        case .expiry: list.sort { ($0.expiresAt ?? .distantFuture) < ($1.expiresAt ?? .distantFuture) }
        }
        if onlineFirst {
            let online = list.filter { status[$0.uuid]?.isOnline == true }
            let offline = list.filter { status[$0.uuid]?.isOnline != true }
            list = online + offline
        }
        return list
    }
}

private struct SummaryHeader: View {
    let store: NodeStore

    var body: some View {
        HStack(spacing: 12) {
            stat(title: "在线", value: "\(store.onlineCount)/\(store.nodes.count)", icon: "dot.radiowaves.left.and.right", tint: .green)
            stat(title: "上传", value: Format.speed(store.totalUpload), icon: "arrow.up", tint: .orange)
            stat(title: "下载", value: Format.speed(store.totalDownload), icon: "arrow.down", tint: .blue)
        }
    }

    private func stat(title: LocalizedStringKey, value: String, icon: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Label(title, systemImage: icon).font(.caption).foregroundStyle(tint)
            Text(verbatim: value).font(.subheadline.weight(.semibold).monospacedDigit()).lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
