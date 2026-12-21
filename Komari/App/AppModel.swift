import Foundation
import Observation
import WidgetKit

/// 全局状态：实例列表、当前实例的客户端、需要重新登录的实例、推送跳转目标。
@MainActor
@Observable
final class AppModel {
    var instances: [Instance] = InstanceStore.load()
    var selectedID: UUID? = InstanceStore.selectedID
    private(set) var client: KomariClient?
    /// 会话失效且无法自动重新登录时，弹出登录表单
    var reloginInstance: Instance?
    /// 点开推送后要打开的节点
    var pendingNodeUUID: String?

    init() {
        if selectedID == nil || !instances.contains(where: { $0.id == selectedID }) {
            selectedID = instances.first?.id
        }
        rebuildClient()
    }

    var selected: Instance? { instances.first { $0.id == selectedID } }

    func rebuildClient() {
        client = selected.map(InstanceStore.client(for:))
    }

    func select(_ instance: Instance) {
        selectedID = instance.id
        InstanceStore.selectedID = instance.id
        rebuildClient()
        WidgetCenter.shared.reloadAllTimelines()
        Task { await PushManager.shared.registerWithInstances() }
    }

    /// 新增或更新实例（按 id），凭据写入钥匙串。
    func save(_ instance: Instance, credential: String?, password: String?) {
        if let index = instances.firstIndex(where: { $0.id == instance.id }) {
            instances[index] = instance
        } else {
            instances.append(instance)
        }
        InstanceStore.save(instances)
        InstanceStore.setCredential(credential, for: instance.id)
        InstanceStore.setPassword(password, for: instance.id)
        select(instance)
    }

    func delete(_ instance: Instance) {
        let client = InstanceStore.client(for: instance)
        Task { await client.logout() }
        instances.removeAll { $0.id == instance.id }
        InstanceStore.save(instances)
        InstanceStore.removeSecrets(for: instance.id)
        if selectedID == instance.id {
            selectedID = instances.first?.id
            InstanceStore.selectedID = selectedID
            rebuildClient()
        }
        WidgetCenter.shared.reloadAllTimelines()
    }

    func move(from source: IndexSet, to destination: Int) {
        instances.move(fromOffsets: source, toOffset: destination)
        InstanceStore.save(instances)
    }

    private var reloginTask: Task<Void, Never>?

    /// 会话失效：密码模式且记住了密码时先静默重新登录，否则弹出登录表单。
    func handleUnauthorized() {
        guard reloginTask == nil, reloginInstance == nil, let instance = selected else { return }
        guard instance.authMode == .password,
              let password = InstanceStore.password(for: instance.id),
              let url = KomariClient.normalizeBaseURL(instance.baseURL)
        else {
            reloginInstance = instance
            return
        }
        reloginTask = Task {
            defer { reloginTask = nil }
            do {
                let token = try await KomariClient.login(baseURL: url, username: instance.username, password: password, otp: nil)
                InstanceStore.setCredential(token, for: instance.id)
                rebuildClient()
            } catch {
                reloginInstance = instance
            }
        }
    }
}
