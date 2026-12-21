import Foundation

/// 实例列表存放在 App Group 的 UserDefaults，凭据存放在钥匙串。
enum InstanceStore {
    private static let listKey = "instances.v1"
    private static let selectedKey = "instances.selected"

    static func load() -> [Instance] {
        guard let data = SharedConfig.defaults.data(forKey: listKey),
              let list = try? JSONDecoder().decode([Instance].self, from: data)
        else { return [] }
        return list
    }

    static func save(_ list: [Instance]) {
        if let data = try? JSONEncoder().encode(list) {
            SharedConfig.defaults.set(data, forKey: listKey)
        }
    }

    static var selectedID: UUID? {
        get { SharedConfig.defaults.string(forKey: selectedKey).flatMap(UUID.init(uuidString:)) }
        set { SharedConfig.defaults.set(newValue?.uuidString, forKey: selectedKey) }
    }

    /// 密码模式下是 session_token，API Key 模式下是 API Key。
    static func credential(for id: UUID) -> String? { Keychain.get("\(id.uuidString).credential") }
    static func setCredential(_ value: String?, for id: UUID) { Keychain.set(value, for: "\(id.uuidString).credential") }

    /// 记住的密码，会话过期时用于自动重新登录（没有两步验证时）。
    static func password(for id: UUID) -> String? { Keychain.get("\(id.uuidString).password") }
    static func setPassword(_ value: String?, for id: UUID) { Keychain.set(value, for: "\(id.uuidString).password") }

    static func removeSecrets(for id: UUID) {
        setCredential(nil, for: id)
        setPassword(nil, for: id)
    }

    static func client(for instance: Instance) -> KomariClient {
        KomariClient(instance: instance, credential: credential(for: instance.id))
    }
}
