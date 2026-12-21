import Foundation
import Security

/// 凭据（会话 token、API Key、密码）存放在钥匙串；签名构建使用共享访问组，小组件也能读取。
enum Keychain {
    private static let service = "com.wugan666.komari"

    private static var groups: [String?] {
        if let group = SharedConfig.keychainGroup { return [group, nil] }
        return [nil]
    }

    private static func query(_ account: String, group: String?) -> [String: Any] {
        var query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        if let group { query[kSecAttrAccessGroup as String] = group }
        return query
    }

    static func set(_ value: String?, for account: String) {
        for group in groups {
            SecItemDelete(query(account, group: group) as CFDictionary)
        }
        guard let value, !value.isEmpty, let data = value.data(using: .utf8) else { return }
        for group in groups {
            var item = query(account, group: group)
            item[kSecValueData as String] = data
            item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
            if SecItemAdd(item as CFDictionary, nil) == errSecSuccess { return }
        }
    }

    static func get(_ account: String) -> String? {
        var lookup = query(account, group: nil)
        lookup[kSecReturnData as String] = true
        lookup[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        guard SecItemCopyMatching(lookup as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data
        else { return nil }
        return String(data: data, encoding: .utf8)
    }
}
