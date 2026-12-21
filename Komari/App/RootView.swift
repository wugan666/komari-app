import SwiftUI

struct RootView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        Group {
            if let instance = model.selected, let client = model.client {
                MainView(client: client)
                    .id("\(instance.id.uuidString)-\(client.credential ?? "")")
            } else {
                NavigationStack {
                    InstanceFormView(mode: .create, isOnboarding: true)
                }
            }
        }
        .onOpenURL { url in
            if url.scheme == "komari", url.host == "node", !url.lastPathComponent.isEmpty {
                model.pendingNodeUUID = url.lastPathComponent
            }
        }
        .sheet(item: $model.reloginInstance) { instance in
            NavigationStack {
                InstanceFormView(mode: .relogin(instance))
            }
        }
    }
}

struct MainView: View {
    let client: KomariClient
    @Environment(AppModel.self) private var model
    @Environment(\.scenePhase) private var scenePhase
    @State private var store: NodeStore
    @State private var tab = Tab.nodes

    enum Tab: Hashable { case nodes, manage, settings }

    init(client: KomariClient) {
        self.client = client
        _store = State(initialValue: NodeStore(client: client))
    }

    var body: some View {
        TabView(selection: $tab) {
            NodeSplitView(store: store)
                .tabItem { Label("节点", systemImage: "server.rack") }
                .tag(Tab.nodes)
            if client.isAdmin {
                ManageView(client: client, store: store)
                    .tabItem { Label("管理", systemImage: "wrench.and.screwdriver") }
                    .tag(Tab.manage)
            }
            SettingsView()
                .tabItem { Label("设置", systemImage: "gearshape") }
                .tag(Tab.settings)
        }
        .onAppear {
            let appModel = model
            store.onUnauthorized = { [weak appModel] in appModel?.handleUnauthorized() }
            store.start()
        }
        .onDisappear { store.stop() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { store.start() } else { store.stop() }
        }
        .onChange(of: model.pendingNodeUUID) { _, uuid in
            if uuid != nil { tab = .nodes }
        }
    }
}
