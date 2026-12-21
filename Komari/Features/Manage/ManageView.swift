import SwiftUI

/// 管理入口：节点管理、批量命令、延迟监测，以及按节点打开终端 / 文件 / 流量 / 回程。
struct ManageView: View {
    let client: KomariClient
    let store: NodeStore

    var body: some View {
        NavigationStack {
            List {
                Section {
                    NavigationLink { ClientsAdminView(client: client, store: store) } label: {
                        Label("节点管理", systemImage: "server.rack")
                    }
                    NavigationLink { ExecView(client: client, store: store) } label: {
                        Label("批量命令", systemImage: "terminal")
                    }
                    NavigationLink { PingTasksView(client: client, store: store) } label: {
                        Label("延迟监测", systemImage: "waveform.path.ecg")
                    }
                }
                Section("工具") {
                    NavigationLink { NodePickerView(store: store, title: "终端") { TerminalScreen(client: client, node: $0) } } label: {
                        Label("终端", systemImage: "apple.terminal")
                    }
                    NavigationLink { NodePickerView(store: store, title: "文件") { FileBrowserView(client: client, node: $0) } } label: {
                        Label("文件", systemImage: "folder")
                    }
                    NavigationLink { NodePickerView(store: store, title: "流量") { TrafficView(client: client, node: $0) } } label: {
                        Label("流量", systemImage: "chart.bar.xaxis")
                    }
                    NavigationLink { NodePickerView(store: store, title: "三网回程") { ReturnRouteView(client: client, node: $0) } } label: {
                        Label("三网回程", systemImage: "point.3.connected.trianglepath.dotted")
                    }
                }
            }
            .navigationTitle("管理")
        }
    }
}

/// 选一个节点再进入工具页
struct NodePickerView<Destination: View>: View {
    let store: NodeStore
    let title: LocalizedStringKey
    @ViewBuilder let destination: (Node) -> Destination
    @State private var search = ""

    var body: some View {
        List(filtered) { node in
            NavigationLink {
                destination(node)
            } label: {
                HStack(spacing: 8) {
                    OnlineDot(online: store.status(for: node.uuid)?.isOnline ?? false)
                    if let region = node.region, !region.isEmpty { Text(verbatim: region) }
                    Text(verbatim: node.displayName)
                }
            }
        }
        .searchable(text: $search)
        .navigationTitle(title)
    }

    private var filtered: [Node] {
        let query = search.lowercased()
        let list = store.nodes.sorted { (store.status(for: $0.uuid)?.isOnline ?? false) && !(store.status(for: $1.uuid)?.isOnline ?? false) }
        guard !query.isEmpty else { return list }
        return list.filter { $0.displayName.lowercased().contains(query) || ($0.region ?? "").contains(query) }
    }
}
