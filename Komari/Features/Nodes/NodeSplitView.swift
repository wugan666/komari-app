import SwiftUI

/// 节点：iPhone 上是列表 → 详情的导航栈，iPad 上是左右分栏。
struct NodeSplitView: View {
    let store: NodeStore
    @Environment(AppModel.self) private var model
    @State private var selection: String?

    var body: some View {
        NavigationSplitView {
            NodeListView(store: store, selection: $selection)
        } detail: {
            NavigationStack {
                if let uuid = selection, store.node(uuid) != nil {
                    NodeDetailView(store: store, uuid: uuid)
                        .id(uuid)
                } else {
                    ContentUnavailableView("选择一个节点", systemImage: "server.rack")
                }
            }
        }
        .onChange(of: model.pendingNodeUUID) { _, uuid in
            guard let uuid else { return }
            selection = uuid
            model.pendingNodeUUID = nil
        }
        .onAppear {
            if let uuid = model.pendingNodeUUID {
                selection = uuid
                model.pendingNodeUUID = nil
            }
        }
    }
}
