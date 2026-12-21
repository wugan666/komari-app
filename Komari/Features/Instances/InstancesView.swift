import SwiftUI

struct InstancesView: View {
    @Environment(AppModel.self) private var model
    @State private var editing: Instance?
    @State private var adding = false
    @State private var deleting: Instance?

    var body: some View {
        List {
            ForEach(model.instances) { instance in
                Button {
                    model.select(instance)
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: instance.displayName).foregroundStyle(.primary)
                            Text(verbatim: "\(instance.displayHost) · \(instance.authMode.title)")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        if instance.id == model.selectedID {
                            Image(systemName: "checkmark").foregroundStyle(Color.accentColor)
                        }
                    }
                }
                .swipeActions {
                    Button(role: .destructive) { deleting = instance } label: { Label("删除", systemImage: "trash") }
                    Button { editing = instance } label: { Label("编辑", systemImage: "pencil") }.tint(.orange)
                }
                .contextMenu {
                    Button { editing = instance } label: { Label("编辑", systemImage: "pencil") }
                    Button(role: .destructive) { deleting = instance } label: { Label("删除", systemImage: "trash") }
                }
            }
            .onMove { model.move(from: $0, to: $1) }
        }
        .navigationTitle("面板")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { adding = true } label: { Image(systemName: "plus") }
            }
            ToolbarItem(placement: .topBarTrailing) { EditButton() }
        }
        .sheet(isPresented: $adding) {
            NavigationStack { InstanceFormView(mode: .create) }
        }
        .sheet(item: $editing) { instance in
            NavigationStack { InstanceFormView(mode: .edit(instance)) }
        }
        .confirmationDialog("删除这个面板？", isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }), titleVisibility: .visible) {
            Button("删除", role: .destructive) {
                if let deleting {
                    Task { await PushManager.shared.unregister(from: deleting) }
                    model.delete(deleting)
                }
                deleting = nil
            }
        } message: {
            Text("会退出登录并删除保存的凭据。")
        }
    }
}
