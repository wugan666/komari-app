import Foundation

/// App 与小组件共享的配置：App Group 与钥匙串访问组（由 Info.plist 注入）。
enum SharedConfig {
    static let appGroup: String =
        (Bundle.main.object(forInfoDictionaryKey: "KomariAppGroup") as? String) ?? "group.com.wugan666.komari"

    /// 签名构建里形如 "ABCDE12345.com.wugan666.komari.shared"；未签名构建没有团队前缀，此时不用访问组。
    static let keychainGroup: String? = {
        guard let value = Bundle.main.object(forInfoDictionaryKey: "KomariKeychainGroup") as? String,
              !value.isEmpty, !value.hasPrefix("$("), !value.hasPrefix("com.")
        else { return nil }
        return value
    }()

    static var defaults: UserDefaults { UserDefaults(suiteName: appGroup) ?? .standard }

    static let repositoryURL = URL(string: "https://github.com/wugan666/komari-ios")!
}
