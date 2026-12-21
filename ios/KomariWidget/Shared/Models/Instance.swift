import Foundation

enum AuthMode: String, Codable, CaseIterable, Identifiable, Sendable {
    case password
    case apiKey
    case guest

    var id: String { rawValue }

    var title: String {
        switch self {
        case .password: return String(localized: "账号密码")
        case .apiKey: return String(localized: "API Key")
        case .guest: return String(localized: "游客")
        }
    }
}

/// 一个 Komari 面板实例。凭据不在这里，存在钥匙串（见 InstanceStore）。
struct Instance: Codable, Identifiable, Hashable, Sendable {
    var id = UUID()
    var name: String
    var baseURL: String
    var authMode: AuthMode
    var username: String = ""
    var createdAt = Date()

    var displayName: String { name.isEmpty ? displayHost : name }
    var displayHost: String { URL(string: baseURL)?.host ?? baseURL }
    var isAdmin: Bool { authMode != .guest }
}
