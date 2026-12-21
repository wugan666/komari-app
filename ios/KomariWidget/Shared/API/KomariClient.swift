import Foundation

enum KomariError: LocalizedError, Equatable {
    case invalidURL
    case unauthorized
    case twoFactorRequired
    case http(Int, String)
    case rpc(Int, String)
    case decoding(String)
    case network(String)

    var errorDescription: String? {
        switch self {
        case .invalidURL: return String(localized: "无效的面板地址")
        case .unauthorized: return String(localized: "登录已失效，请重新登录")
        case .twoFactorRequired: return String(localized: "需要两步验证码")
        case let .http(code, message): return message.isEmpty ? "HTTP \(code)" : message
        case let .rpc(_, message): return message
        case let .decoding(message): return String(localized: "数据解析失败：\(message)")
        case let .network(message): return message
        }
    }

    /// 权限不足（游客或 API Key 缺少 scope）
    var isPermissionDenied: Bool {
        if case let .rpc(code, _) = self { return code == -32041 }
        if case let .http(code, _) = self { return code == 403 }
        return false
    }
}

private struct RPCErrorBody: Decodable {
    let code: Int
    let message: String
}

private struct RPCEnvelope<T: Decodable>: Decodable {
    let result: T?
    let error: RPCErrorBody?
}

/// 访问 Komari 主控的客户端：JSON-RPC（POST /api/rpc2）、普通 HTTP 与 WebSocket 请求都由它加上认证头。
///
/// - 密码登录：Cookie: session_token=…
/// - API Key：Authorization: Bearer …
/// - 游客：不带认证
/// 所有请求都带 Origin（主控会校验 WebSocket 与跨域请求的来源）。
final class KomariClient: @unchecked Sendable {
    let instance: Instance
    let baseURL: URL
    let credential: String?
    let session: URLSession

    private let lock = NSLock()
    private var requestID = 0

    static let sharedSession: URLSession = {
        let config = URLSessionConfiguration.default
        config.httpCookieStorage = nil
        config.httpShouldSetCookies = false
        config.httpCookieAcceptPolicy = .never
        // 每个请求自己设置超时（URLRequest.timeoutInterval）；这里放宽，避免分块上传、批量命令和终端被提前断开
        config.timeoutIntervalForRequest = 300
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        return URLSession(configuration: config)
    }()

    static let userAgent: String = {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        return "Komari-iOS/\(version)"
    }()

    init(instance: Instance, credential: String?) {
        self.instance = instance
        self.baseURL = KomariClient.normalizeBaseURL(instance.baseURL) ?? URL(string: "https://invalid.invalid")!
        self.credential = credential
        self.session = KomariClient.sharedSession
    }

    var isAdmin: Bool { instance.isAdmin }

    /// 补全协议（默认 https），去掉末尾的斜杠。
    static func normalizeBaseURL(_ raw: String) -> URL? {
        var text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        while text.hasSuffix("/") { text.removeLast() }
        guard !text.isEmpty else { return nil }
        let lower = text.lowercased()
        if !lower.hasPrefix("http://") && !lower.hasPrefix("https://") { text = "https://" + text }
        guard let url = URL(string: text), let host = url.host, !host.isEmpty else { return nil }
        return url
    }

    var origin: String {
        let scheme = baseURL.scheme ?? "https"
        var host = baseURL.host ?? ""
        if host.contains(":") { host = "[\(host)]" }
        if let port = baseURL.port { return "\(scheme)://\(host):\(port)" }
        return "\(scheme)://\(host)"
    }

    // MARK: - URL 与请求

    func url(_ path: String, query: [URLQueryItem] = []) -> URL {
        var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false) ?? URLComponents()
        var basePath = components.path
        while basePath.hasSuffix("/") { basePath.removeLast() }
        components.path = basePath + (path.hasPrefix("/") ? path : "/" + path)
        components.queryItems = query.isEmpty ? nil : query
        return components.url ?? baseURL
    }

    func webSocketURL(_ path: String, query: [URLQueryItem] = []) -> URL {
        var components = URLComponents(url: url(path, query: query), resolvingAgainstBaseURL: false) ?? URLComponents()
        components.scheme = baseURL.scheme?.lowercased() == "http" ? "ws" : "wss"
        return components.url ?? baseURL
    }

    func authorize(_ request: inout URLRequest) {
        request.setValue(origin, forHTTPHeaderField: "Origin")
        request.setValue(KomariClient.userAgent, forHTTPHeaderField: "User-Agent")
        guard let credential, !credential.isEmpty else { return }
        switch instance.authMode {
        case .apiKey: request.setValue("Bearer \(credential)", forHTTPHeaderField: "Authorization")
        case .password: request.setValue("session_token=\(credential)", forHTTPHeaderField: "Cookie")
        case .guest: break
        }
    }

    func request(_ path: String, method: String = "GET", query: [URLQueryItem] = [], timeout: TimeInterval = 30) -> URLRequest {
        var request = URLRequest(url: url(path, query: query), timeoutInterval: timeout)
        request.httpMethod = method
        authorize(&request)
        return request
    }

    /// 带认证头与 Origin 的 WebSocket 请求，交给 URLSessionWebSocketTask。
    func webSocketRequest(_ path: String, query: [URLQueryItem] = []) -> URLRequest {
        var request = URLRequest(url: webSocketURL(path, query: query))
        authorize(&request)
        return request
    }

    /// 发送请求；非 2xx 转成 KomariError（401 → .unauthorized）。
    @discardableResult
    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch let error as URLError where error.code == .cancelled {
            throw CancellationError()
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw KomariError.network(error.localizedDescription)
        }
        guard let http = response as? HTTPURLResponse else { throw KomariError.network("No HTTP response") }
        if (200..<300).contains(http.statusCode) { return (data, http) }
        if http.statusCode == 401 { throw KomariError.unauthorized }
        throw KomariError.http(http.statusCode, KomariClient.errorMessage(from: data))
    }

    static func errorMessage(from data: Data) -> String {
        if let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] {
            if let message = object["message"] as? String, !message.isEmpty { return message }
            if let error = object["error"] as? [String: Any], let message = error["message"] as? String { return message }
            if let error = object["error"] as? String { return error }
        }
        return String(decoding: data.prefix(300), as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: - JSON-RPC

    private func nextRequestID() -> Int {
        lock.lock()
        defer { lock.unlock() }
        requestID += 1
        return requestID
    }

    func rpcData(_ method: String, _ params: [String: Any]?, timeout: TimeInterval = 30) async throws -> Data {
        var request = self.request("/api/rpc2", method: "POST", timeout: timeout)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        var body: [String: Any] = ["jsonrpc": "2.0", "id": nextRequestID(), "method": method]
        if let params { body["params"] = params }
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, _) = try await send(request)
        return data
    }

    /// 调用 RPC 方法并把 result 解码为 T（模型字段名与 JSON 键名一致，没有键名转换）。
    func call<T: Decodable>(_ method: String, _ params: [String: Any]? = nil, as type: T.Type = T.self, timeout: TimeInterval = 30) async throws -> T {
        let data = try await rpcData(method, params, timeout: timeout)
        return try KomariClient.decodeRPC(data, as: T.self)
    }

    /// 结果结构不固定或不关心结果时使用。
    @discardableResult
    func callJSON(_ method: String, _ params: [String: Any]? = nil, timeout: TimeInterval = 30) async throws -> JSONValue {
        try await call(method, params, as: JSONValue.self, timeout: timeout)
    }

    static func decodeRPC<T: Decodable>(_ data: Data, as type: T.Type) throws -> T {
        let envelope: RPCEnvelope<T>
        do {
            envelope = try JSONDecoder().decode(RPCEnvelope<T>.self, from: data)
        } catch {
            if let body = try? JSONDecoder().decode(RPCEnvelope<JSONValue>.self, from: data), let rpcError = body.error {
                throw KomariError.rpc(rpcError.code, rpcError.message)
            }
            throw KomariError.decoding(describe(error))
        }
        if let rpcError = envelope.error { throw KomariError.rpc(rpcError.code, rpcError.message) }
        if let result = envelope.result { return result }
        if let empty = JSONValue.null as? T { return empty }
        throw KomariError.decoding("empty result")
    }

    static func describe(_ error: Error) -> String {
        guard let error = error as? DecodingError else { return error.localizedDescription }
        func path(_ context: DecodingError.Context) -> String {
            context.codingPath.map { $0.intValue.map(String.init) ?? $0.stringValue }.joined(separator: ".")
        }
        switch error {
        case let .keyNotFound(key, context): return "missing \(key.stringValue) at \(path(context))"
        case let .typeMismatch(type, context): return "type \(type) at \(path(context))"
        case let .valueNotFound(type, context): return "null \(type) at \(path(context))"
        case let .dataCorrupted(context): return "corrupted at \(path(context))"
        @unknown default: return error.localizedDescription
        }
    }

    // MARK: - 登录

    /// 账号密码登录（POST /api/login），返回 session_token。开启两步验证且没给验证码时抛出 .twoFactorRequired。
    static func login(baseURL: URL, username: String, password: String, otp: String?) async throws -> String {
        let probe = KomariClient(instance: Instance(name: "", baseURL: baseURL.absoluteString, authMode: .password), credential: nil)
        var request = probe.request("/api/login", method: "POST", timeout: 20)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        var body: [String: Any] = ["username": username, "password": password]
        if let otp, !otp.isEmpty { body["2fa_code"] = otp }
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await sharedSession.data(for: request)
        } catch {
            throw KomariError.network(error.localizedDescription)
        }
        guard let http = response as? HTTPURLResponse else { throw KomariError.network("No HTTP response") }
        let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
        if (object?["requires_2fa"] as? Bool) == true { throw KomariError.twoFactorRequired }
        guard (200..<300).contains(http.statusCode) else {
            throw KomariError.http(http.statusCode, errorMessage(from: data))
        }
        if let token = sessionToken(from: http) { return token }
        throw KomariError.http(http.statusCode, String(localized: "登录成功但没有收到会话"))
    }

    static func sessionToken(from response: HTTPURLResponse) -> String? {
        for (key, value) in response.allHeaderFields {
            guard let name = key as? String, name.lowercased() == "set-cookie", let header = value as? String else { continue }
            guard let range = header.range(of: "session_token=") else { continue }
            let token = header[range.upperBound...].prefix { $0 != ";" && $0 != "," && $0 != " " }
            if !token.isEmpty { return String(token) }
        }
        return nil
    }

    func logout() async {
        guard instance.authMode == .password else { return }
        _ = try? await send(request("/api/logout", method: "POST", timeout: 10))
    }
}
