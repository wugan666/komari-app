import Foundation
import Observation

// 远程文件管理的数据模型与接口封装。参数与结果字段对照官方 Web 面板
// （komari-web/src/pages/terminal/useRemoteFileService.ts、useRemoteFileUpload.ts）
// 与主控实现（komari/web/rpc/jsonrpc/admin.file.go、komari/web/filemanager/transfer.go）。

/// admin:fileList / fileStat / fileListRoots 返回的条目（agent server/files.go 的 fileInfo，Rust agent 同构）。
struct FilesEntry: Decodable, Identifiable, Hashable, Sendable {
    var name: String?
    var path: String
    var is_dir: Bool?
    var is_symlink: Bool?
    var size: Int64?
    var mode: String?
    var mode_octal: String?
    var uid: Int?
    var gid: Int?
    var owner: String?
    var group: String?
    var modified_at: String?
    var target: String?

    var id: String { path }
    var isDirectory: Bool { is_dir ?? false }
    var isSymlink: Bool { is_symlink ?? false }
    var byteSize: Int64 { max(size ?? 0, 0) }
    var modifiedAt: Date? { KomariDate.parse(modified_at) }

    var displayName: String {
        if let name, !name.isEmpty { return name }
        return FilesPath.basename(path)
    }

    /// Windows agent 的 uid/gid 为 -1，不支持修改所有者
    var supportsOwnership: Bool { (uid ?? -1) >= 0 }

    /// "owner:group"，名称缺失时用数字 ID
    var ownership: String? {
        let user = FilesEntry.accountLabel(owner, uid)
        let team = FilesEntry.accountLabel(group, gid)
        if user.isEmpty && team.isEmpty { return nil }
        return "\(user):\(team)"
    }

    private static func accountLabel(_ name: String?, _ id: Int?) -> String {
        if let name, !name.isEmpty { return name }
        if let id, id >= 0 { return String(id) }
        return ""
    }
}

/// admin:fileSearch 的单条结果：{ path, line, text?, is_dir }
struct FilesSearchMatch: Decodable, Identifiable, Hashable, Sendable {
    var path: String
    var line: Int?
    var text: String?
    var is_dir: Bool?

    var id: String { "\(path)#\(line ?? 0)" }
    var isDirectory: Bool { is_dir ?? false }
}

enum FilesError: LocalizedError {
    case tooLarge
    case binary
    case notUTF8
    case invalidResponse
    case readFailed

    var errorDescription: String? {
        switch self {
        case .tooLarge: return String(localized: "文件超过 1 MB，无法在线编辑，请下载后查看")
        case .binary: return String(localized: "这是二进制文件，无法以文本方式打开")
        case .notUTF8: return String(localized: "文件不是 UTF-8 文本，无法在线编辑")
        case .invalidResponse: return String(localized: "主控返回了无法识别的数据")
        case .readFailed: return String(localized: "读取本地文件失败")
        }
    }
}

/// 远程路径工具（与 Web 面板 fileManagerApi.ts 的 normalize/join/dirname/basename 一致；
/// Windows agent 会把盘符虚拟化为 /C/...，所以只需处理 POSIX 风格路径）。
enum FilesPath {
    static func normalize(_ value: String) -> String {
        var text = value.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: "\\", with: "/")
        while text.contains("//") { text = text.replacingOccurrences(of: "//", with: "/") }
        if text.count > 1 && text.hasSuffix("/") { text.removeLast() }
        return text.isEmpty ? "/" : text
    }

    static func join(_ directory: String, _ name: String) -> String {
        let base = normalize(directory)
        return normalize(base.hasSuffix("/") ? base + name : base + "/" + name)
    }

    static func dirname(_ value: String) -> String {
        let text = normalize(value)
        guard text != "/", let index = text.lastIndex(of: "/") else { return "/" }
        if index == text.startIndex { return "/" }
        return String(text[..<index])
    }

    static func basename(_ value: String) -> String {
        let text = normalize(value)
        if text == "/" { return "/" }
        guard let index = text.lastIndex(of: "/") else { return text }
        let name = String(text[text.index(after: index)...])
        return name.isEmpty ? "/" : name
    }

    /// 相对 root 的路径（不在 root 下时返回绝对路径）
    static func relative(_ value: String, to root: String) -> String {
        let base = normalize(root)
        let text = normalize(value)
        if base == "/" { return String(text.dropFirst()) }
        if text.hasPrefix(base + "/") { return String(text.dropFirst(base.count + 1)) }
        return text
    }

    static func crumbs(_ value: String) -> [FilesCrumb] {
        var result = [FilesCrumb(name: "/", path: "/")]
        var current = ""
        for part in normalize(value).split(separator: "/") {
            current += "/" + String(part)
            result.append(FilesCrumb(name: String(part), path: current))
        }
        return result
    }

    /// 文件夹在前，再按名称自然排序
    static func sorted(_ entries: [FilesEntry]) -> [FilesEntry] {
        entries.sorted { lhs, rhs in
            if lhs.isDirectory != rhs.isDirectory { return lhs.isDirectory }
            return lhs.displayName.localizedStandardCompare(rhs.displayName) == .orderedAscending
        }
    }
}

struct FilesCrumb: Identifiable, Hashable {
    var name: String
    var path: String
    var id: String { path }
}

/// 主控文件接口。JSON-RPC 用于元数据与文件系统操作，文件内容走 HTTP 传输端点（与 Web 面板相同）。
enum FilesAPI {
    /// 在线编辑上限，等于主控 admin:fileRead 的单次上限（MaxRPCFileReadBytes = 1 MiB）
    static let maxEditableBytes: Int64 = 1 << 20
    /// 不超过该大小的文件用单次 PUT 上传，更大的走分片上传
    static let directUploadLimit: Int64 = 4 << 20
    private static let defaultChunkSize: Int64 = 8 << 20
    private static let minChunkSize: Int64 = 1 << 20

    private struct SearchResult: Decodable {
        var matches: [FilesSearchMatch]?
        var limited: Bool?
    }

    /// admin:fileRead：{ path, offset, bytes_read, total_size, eof, encoding, utf8_valid?, content }
    private struct ReadResult: Decodable {
        var total_size: Int64?
        var bytes_read: Int64?
        var eof: Bool?
        var encoding: String?
        var content: String?
    }

    /// 分片上传 init 的 data：{ upload_id, chunk_size, chunk_count, next_offset, next_chunk_index, complete }
    private struct UploadSession: Decodable {
        var upload_id: String?
        var chunk_size: Int64?
        var chunk_count: Int64?
        var complete: Bool?
    }

    /// 普通 HTTP 接口的统一响应 { status, message, data }
    private struct Envelope<T: Decodable>: Decodable {
        var status: String?
        var message: String?
        var data: T?
    }

    // MARK: JSON-RPC

    static func list(_ client: KomariClient, uuid: String, path: String) async throws -> [FilesEntry] {
        try await client.call("admin:fileList", ["uuid": uuid, "path": path], as: [FilesEntry].self, timeout: 45)
    }

    static func stat(_ client: KomariClient, uuid: String, path: String) async throws -> FilesEntry {
        try await client.call("admin:fileStat", ["uuid": uuid, "path": path], as: FilesEntry.self, timeout: 45)
    }

    static func roots(_ client: KomariClient, uuid: String) async throws -> [FilesEntry] {
        try await client.call("admin:fileListRoots", ["uuid": uuid], as: [FilesEntry].self, timeout: 45)
    }

    static func mkdir(_ client: KomariClient, uuid: String, path: String, mode: String = "0755") async throws {
        try await client.callJSON("admin:fileMkdir", ["uuid": uuid, "path": path, "mode": mode], timeout: 45)
    }

    static func delete(_ client: KomariClient, uuid: String, path: String) async throws {
        try await client.callJSON("admin:fileDelete", ["uuid": uuid, "path": path], timeout: 45)
    }

    static func move(_ client: KomariClient, uuid: String, source: String, destination: String) async throws {
        try await client.callJSON("admin:fileMove", ["uuid": uuid, "source": source, "destination": destination], timeout: 45)
    }

    static func copy(_ client: KomariClient, uuid: String, source: String, destination: String) async throws {
        try await client.callJSON("admin:fileCopy", ["uuid": uuid, "source": source, "destination": destination], timeout: 45)
    }

    static func chmod(_ client: KomariClient, uuid: String, path: String, mode: String) async throws {
        try await client.callJSON("admin:fileChmod", ["uuid": uuid, "path": path, "mode": mode], timeout: 45)
    }

    static func chown(_ client: KomariClient, uuid: String, path: String, owner: String, group: String) async throws {
        try await client.callJSON("admin:fileChown", ["uuid": uuid, "path": path, "owner": owner, "group": group], timeout: 45)
    }

    /// 主控为搜索单独放宽到 90 秒
    static func search(_ client: KomariClient, uuid: String, path: String, query: String, content: Bool) async throws -> (matches: [FilesSearchMatch], limited: Bool) {
        let result: SearchResult = try await client.call("admin:fileSearch", [
            "uuid": uuid,
            "path": path,
            "query": query,
            "content": content,
        ], timeout: 100)
        return (result.matches ?? [], result.limited ?? false)
    }

    /// 读取小文本文件：超过 1 MB、含 NUL 字节或不是 UTF-8 时拒绝。
    static func readText(_ client: KomariClient, uuid: String, path: String) async throws -> String {
        let result: ReadResult = try await client.call("admin:fileRead", [
            "uuid": uuid,
            "path": path,
            "offset": 0,
            "limit": Int(maxEditableBytes),
            "encoding": "base64",
        ], timeout: 90)
        if let total = result.total_size, total > maxEditableBytes { throw FilesError.tooLarge }
        if result.eof == false { throw FilesError.tooLarge }
        guard let data = Data(base64Encoded: result.content ?? "") else { throw FilesError.invalidResponse }
        if data.contains(0) { throw FilesError.binary }
        guard let text = String(data: data, encoding: .utf8) else { throw FilesError.notUTF8 }
        return text
    }

    /// 写入文本（主控上限 4 MiB）；空字符串会创建空文件。
    static func write(_ client: KomariClient, uuid: String, path: String, content: String) async throws {
        try await client.callJSON("admin:fileWrite", [
            "uuid": uuid,
            "path": path,
            "content": content,
            "encoding": "utf8",
        ], timeout: 120)
    }

    // MARK: HTTP 传输

    private static func uploadPath(_ uuid: String) -> String { "/api/admin/client/\(uuid)/file/upload" }

    /// URLComponents 不转义查询值里的 "+" 与 ";"，Go 会把 "+" 解析成空格、丢弃含 ";" 的参数，这里补上转义。
    private static func escapeQuerySpecials(_ request: inout URLRequest) {
        guard let url = request.url,
              var components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let query = components.percentEncodedQuery,
              query.contains("+") || query.contains(";") else { return }
        components.percentEncodedQuery = query
            .replacingOccurrences(of: "+", with: "%2B")
            .replacingOccurrences(of: ";", with: "%3B")
        if let fixed = components.url { request.url = fixed }
    }

    /// GET /api/admin/client/:uuid/file/download?path=… 下载到临时目录，文件名保持原名。
    static func download(_ client: KomariClient, uuid: String, path: String, name: String) async throws -> URL {
        var request = client.request("/api/admin/client/\(uuid)/file/download", query: [URLQueryItem(name: "path", value: path)], timeout: 120)
        escapeQuerySpecials(&request)
        let location: URL
        let response: URLResponse
        do {
            (location, response) = try await client.session.download(for: request)
        } catch let error as URLError where error.code == .cancelled {
            throw CancellationError()
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw KomariError.network(error.localizedDescription)
        }
        let fileManager = FileManager.default
        guard let http = response as? HTTPURLResponse else {
            try? fileManager.removeItem(at: location)
            throw KomariError.network("No HTTP response")
        }
        guard (200..<300).contains(http.statusCode) else {
            let body = (try? Data(contentsOf: location)) ?? Data()
            try? fileManager.removeItem(at: location)
            if http.statusCode == 401 { throw KomariError.unauthorized }
            throw KomariError.http(http.statusCode, KomariClient.errorMessage(from: body))
        }
        let root = fileManager.temporaryDirectory.appendingPathComponent("KomariDownloads", isDirectory: true)
        try? fileManager.removeItem(at: root) // 只保留最近一次下载
        let folder = root.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try fileManager.createDirectory(at: folder, withIntermediateDirectories: true)
        let destination = folder.appendingPathComponent(safeFileName(name))
        try fileManager.moveItem(at: location, to: destination)
        return destination
    }

    private static func safeFileName(_ name: String) -> String {
        let cleaned = name
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: ":", with: "_")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if cleaned.isEmpty || cleaned == "." || cleaned == ".." { return "download" }
        return cleaned
    }

    /// 上传本地文件到 remotePath：小文件 PUT ?path=（原始请求体），大文件走 init / chunk / merge 分片上传。
    /// 遇到 413（反向代理限制请求体）时把分片减半重试，与 Web 面板的自适应策略一致。
    static func upload(
        _ client: KomariClient,
        uuid: String,
        fileURL: URL,
        to remotePath: String,
        progress: @escaping @MainActor @Sendable (Int64, Int64) -> Void
    ) async throws {
        let values = try fileURL.resourceValues(forKeys: [.fileSizeKey, .totalFileSizeKey])
        let size = Int64(values.fileSize ?? values.totalFileSize ?? 0)
        if size <= directUploadLimit {
            var request = client.request(uploadPath(uuid), method: "PUT", query: [URLQueryItem(name: "path", value: remotePath)], timeout: 120)
            escapeQuerySpecials(&request)
            request.setValue("application/octet-stream", forHTTPHeaderField: "Content-Type")
            let data = try Data(contentsOf: fileURL)
            request.httpBody = data
            await progress(0, Int64(data.count))
            try await client.send(request)
            await progress(Int64(data.count), Int64(data.count))
            return
        }
        var chunkSize = defaultChunkSize
        while true {
            do {
                try await chunkedUpload(client, uuid: uuid, fileURL: fileURL, size: size, remotePath: remotePath, chunkSize: chunkSize, progress: progress)
                return
            } catch let error as KomariError {
                if case .http(413, _) = error, chunkSize > minChunkSize {
                    chunkSize = max(minChunkSize, chunkSize / 2)
                    await progress(0, size)
                    continue
                }
                throw error
            }
        }
    }

    private static func chunkedUpload(
        _ client: KomariClient,
        uuid: String,
        fileURL: URL,
        size: Int64,
        remotePath: String,
        chunkSize requested: Int64,
        progress: @escaping @MainActor @Sendable (Int64, Int64) -> Void
    ) async throws {
        let session = try await uploadControl(client, uuid: uuid, operation: "init", body: [
            "path": remotePath,
            "size": size,
            "chunk_size": requested,
        ], as: UploadSession.self)
        if session.complete == true {
            await progress(size, size)
            return
        }
        guard let uploadID = session.upload_id, !uploadID.isEmpty else { throw FilesError.invalidResponse }
        let chunkSize = session.chunk_size.flatMap { $0 > 0 ? $0 : nil } ?? requested
        let count = session.chunk_count.flatMap { $0 > 0 ? $0 : nil } ?? (size + chunkSize - 1) / chunkSize

        let handle = try FileHandle(forReadingFrom: fileURL)
        defer { try? handle.close() }
        do {
            for index in 0..<count {
                try Task.checkCancellation()
                let offset = index * chunkSize
                let length = min(chunkSize, size - offset)
                try handle.seek(toOffset: UInt64(offset))
                let data = try handle.read(upToCount: Int(length)) ?? Data()
                guard Int64(data.count) == length else { throw FilesError.readFailed }
                try await sendChunk(client, uuid: uuid, uploadID: uploadID, index: index, data: data)
                await progress(offset + length, size)
            }
            _ = try await uploadControl(client, uuid: uuid, operation: "merge", body: ["upload_id": uploadID], as: JSONValue.self)
        } catch {
            cancelUpload(client, uuid: uuid, uploadID: uploadID)
            throw error
        }
    }

    /// 分片请求体为原始字节（POST；PUT 在主控里表示整文件直传）。可重试的错误最多重试 2 次。
    private static func sendChunk(_ client: KomariClient, uuid: String, uploadID: String, index: Int64, data: Data) async throws {
        var attempt = 0
        while true {
            var request = client.request(uploadPath(uuid), method: "POST", query: [
                URLQueryItem(name: "operation", value: "chunk"),
                URLQueryItem(name: "upload_id", value: uploadID),
                URLQueryItem(name: "chunk_index", value: String(index)),
            ], timeout: 300)
            request.setValue("application/octet-stream", forHTTPHeaderField: "Content-Type")
            request.httpBody = data
            do {
                try await client.send(request)
                return
            } catch let error as KomariError where attempt < 2 && isRetryable(error) {
                attempt += 1
                try await Task.sleep(for: .milliseconds(500 * (1 << attempt)))
            }
        }
    }

    private static func isRetryable(_ error: KomariError) -> Bool {
        switch error {
        case let .http(code, message):
            let lower = message.lowercased()
            if lower.contains("unsupported") || lower.contains("does not support") || lower.contains("disabled") { return false }
            return [408, 425, 429, 500, 502, 503, 504].contains(code)
        case .network:
            return true
        default:
            return false
        }
    }

    private static func uploadControl<T: Decodable>(_ client: KomariClient, uuid: String, operation: String, body: [String: Any], as type: T.Type) async throws -> T {
        var request = client.request(uploadPath(uuid), method: "POST", query: [URLQueryItem(name: "operation", value: operation)], timeout: 120)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, _) = try await client.send(request)
        let envelope: Envelope<T>
        do {
            envelope = try JSONDecoder().decode(Envelope<T>.self, from: data)
        } catch {
            throw KomariError.decoding(KomariClient.describe(error))
        }
        if let status = envelope.status, status != "success" {
            throw KomariError.http(200, envelope.message ?? status)
        }
        guard let payload = envelope.data else { throw FilesError.invalidResponse }
        return payload
    }

    /// 失败或取消时通知主控清理分片会话（不随当前任务取消）
    private static func cancelUpload(_ client: KomariClient, uuid: String, uploadID: String) {
        var request = client.request(uploadPath(uuid), method: "POST", query: [
            URLQueryItem(name: "operation", value: "cancel"),
            URLQueryItem(name: "upload_id", value: uploadID),
        ], timeout: 30)
        request.httpBody = Data()
        let finalRequest = request
        Task.detached {
            _ = try? await client.send(finalRequest)
        }
    }
}

// MARK: - 浏览器状态

struct FilesTransfer: Equatable {
    enum Kind: Equatable {
        case upload
        case download
    }

    var kind: Kind
    var name: String
    var fraction: Double?
    var sent: Int64 = 0
    var total: Int64 = 0
    var index = 1
    var count = 1
}

struct FilesShareItem: Identifiable {
    let id = UUID()
    let url: URL
}

@MainActor
@Observable
final class FilesBrowserModel {
    let client: KomariClient
    let uuid: String

    private(set) var path = ""
    private(set) var entries: [FilesEntry] = []
    private(set) var isLoading = false
    private(set) var loadError: String?
    private(set) var isBusy = false
    var operationError: String?

    var searchText = ""
    var searchContent = false
    private(set) var searchResults: [FilesSearchMatch]?
    private(set) var searchLimited = false
    private(set) var isSearching = false

    private(set) var transfer: FilesTransfer?
    var shareItem: FilesShareItem?

    @ObservationIgnored private var started = false
    /// 起始目录已确定（首次加载因节点离线失败时，下拉刷新会重新解析主目录）
    @ObservationIgnored private var resolvedStart = false
    @ObservationIgnored private var loadGeneration = 0
    @ObservationIgnored private var searchGeneration = 0
    @ObservationIgnored private var transferTask: Task<Void, Never>?

    init(client: KomariClient, uuid: String) {
        self.client = client
        self.uuid = uuid
    }

    // MARK: 加载与导航

    /// 起始目录：用户主目录（agent 会把 ~ 解析成绝对路径），失败时用 fileListRoots 的第一个根，最后退回 /。
    func start() async {
        guard !started else { return }
        started = true
        isLoading = true
        var target = "/"
        do {
            let home = try await FilesAPI.stat(client, uuid: uuid, path: "~")
            if home.isDirectory, !home.path.isEmpty { target = home.path }
        } catch is CancellationError {
            started = false
            isLoading = false
            return
        } catch {
            if FilesBrowserModel.isAgentUnavailable(error) {
                path = "/"
                loadError = error.localizedDescription
                isLoading = false
                return
            }
            if let roots = try? await FilesAPI.roots(client, uuid: uuid), let first = roots.first, !first.path.isEmpty {
                target = first.path
            }
        }
        resolvedStart = true
        await load(target)
    }

    /// 节点离线、agent 不支持、超时或无权限时不再尝试其他起始目录，直接显示主控的错误信息。
    private static func isAgentUnavailable(_ error: Error) -> Bool {
        guard let failure = error as? KomariError else { return false }
        switch failure {
        case let .rpc(code, _):
            // -32051 Unavailable（离线）、-32050 Unimplemented、-32011 DeadlineExceeded、-32041 PermissionDenied
            return code == -32051 || code == -32050 || code == -32011 || code == -32041
        case .unauthorized, .http, .network, .invalidURL:
            return true
        default:
            return false
        }
    }

    func load(_ target: String) async {
        let normalized = FilesPath.normalize(target)
        loadGeneration += 1
        let generation = loadGeneration
        isLoading = true
        defer {
            if generation == loadGeneration { isLoading = false }
        }
        do {
            let items = try await FilesAPI.list(client, uuid: uuid, path: normalized)
            guard generation == loadGeneration else { return }
            entries = FilesPath.sorted(items)
            path = normalized
            loadError = nil
        } catch is CancellationError {
            return
        } catch {
            guard generation == loadGeneration else { return }
            if path.isEmpty || path == normalized {
                path = normalized
                loadError = error.localizedDescription
            } else {
                // 进入其他目录失败：留在当前目录，弹出错误
                operationError = error.localizedDescription
            }
        }
    }

    func reload() async {
        if !resolvedStart {
            started = false
            await start()
        } else {
            await load(path)
        }
    }

    func navigate(to target: String) {
        clearSearch(resetText: true)
        Task { await self.load(target) }
    }

    func goUp() {
        guard !path.isEmpty, path != "/" else { return }
        navigate(to: FilesPath.dirname(path))
    }

    /// 跳转到输入的路径（支持 ~）：先 fileStat 取得绝对路径，是文件则打开其所在目录。
    func goTo(_ text: String) async {
        let target = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !target.isEmpty else { return }
        isBusy = true
        defer { isBusy = false }
        do {
            let entry = try await FilesAPI.stat(client, uuid: uuid, path: target)
            clearSearch(resetText: true)
            await load(entry.isDirectory ? entry.path : FilesPath.dirname(entry.path))
        } catch is CancellationError {
        } catch {
            operationError = error.localizedDescription
        }
    }

    // MARK: 搜索

    func runSearch() {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty, !path.isEmpty else {
            clearSearch()
            return
        }
        searchGeneration += 1
        let generation = searchGeneration
        let root = path
        let content = searchContent
        isSearching = true
        searchResults = nil
        searchLimited = false
        Task {
            do {
                let result = try await FilesAPI.search(self.client, uuid: self.uuid, path: root, query: query, content: content)
                guard generation == self.searchGeneration else { return }
                self.searchResults = result.matches
                self.searchLimited = result.limited
            } catch is CancellationError {
            } catch {
                guard generation == self.searchGeneration else { return }
                self.operationError = error.localizedDescription
            }
            if generation == self.searchGeneration { self.isSearching = false }
        }
    }

    func clearSearch(resetText: Bool = false) {
        searchGeneration += 1
        searchResults = nil
        searchLimited = false
        isSearching = false
        if resetText { searchText = "" }
    }

    // MARK: 文件操作

    private func perform(_ work: () async throws -> Void) async {
        isBusy = true
        do {
            try await work()
        } catch is CancellationError {
        } catch {
            operationError = error.localizedDescription
        }
        isBusy = false
        if !path.isEmpty { await load(path) }
    }

    private func validName(_ text: String) -> String? {
        let name = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return nil }
        if name.contains("/") || name == "." || name == ".." {
            operationError = String(localized: "名称不能包含 /，也不能是 . 或 ..")
            return nil
        }
        return name
    }

    func createFolder(named text: String) async {
        guard let name = validName(text) else { return }
        let target = FilesPath.join(path, name)
        await perform { try await FilesAPI.mkdir(client, uuid: uuid, path: target) }
    }

    func createFile(named text: String) async {
        guard let name = validName(text) else { return }
        let target = FilesPath.join(path, name)
        if entries.contains(where: { $0.path == target }) {
            operationError = String(localized: "同名文件或文件夹已存在")
            return
        }
        await perform { try await FilesAPI.write(client, uuid: uuid, path: target, content: "") }
    }

    func rename(_ entry: FilesEntry, to text: String) async {
        guard let name = validName(text), name != entry.displayName else { return }
        let destination = FilesPath.join(FilesPath.dirname(entry.path), name)
        await perform { try await FilesAPI.move(client, uuid: uuid, source: entry.path, destination: destination) }
    }

    /// 与 Web 面板一致：目标为目录，最终路径 = 目录 + 原文件名。
    func move(_ entry: FilesEntry, toDirectory text: String) async {
        let directory = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !directory.isEmpty else { return }
        let destination = FilesPath.join(directory, FilesPath.basename(entry.path))
        guard destination != entry.path else { return }
        await perform { try await FilesAPI.move(client, uuid: uuid, source: entry.path, destination: destination) }
    }

    func copy(_ entry: FilesEntry, toDirectory text: String) async {
        let directory = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !directory.isEmpty else { return }
        let destination = FilesPath.join(directory, FilesPath.basename(entry.path))
        guard destination != entry.path else {
            operationError = String(localized: "目标位置与原位置相同")
            return
        }
        await perform { try await FilesAPI.copy(client, uuid: uuid, source: entry.path, destination: destination) }
    }

    func delete(_ entry: FilesEntry) async {
        await perform { try await FilesAPI.delete(client, uuid: uuid, path: entry.path) }
    }

    func chmod(_ entry: FilesEntry, mode text: String) async {
        let mode = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard (3...4).contains(mode.count), mode.allSatisfy({ "01234567".contains($0) }) else {
            operationError = String(localized: "权限需为 3 到 4 位八进制数字，例如 0644")
            return
        }
        await perform { try await FilesAPI.chmod(client, uuid: uuid, path: entry.path, mode: mode) }
    }

    func chown(_ entry: FilesEntry, owner text: String, group groupText: String) async {
        let owner = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let group = groupText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !owner.isEmpty || !group.isEmpty else {
            operationError = String(localized: "请至少填写用户或用户组")
            return
        }
        await perform { try await FilesAPI.chown(client, uuid: uuid, path: entry.path, owner: owner, group: group) }
    }

    // MARK: 传输

    func download(_ entry: FilesEntry) {
        guard transferTask == nil else {
            operationError = String(localized: "已有传输任务正在进行")
            return
        }
        transfer = FilesTransfer(kind: .download, name: entry.displayName, fraction: nil, total: entry.byteSize)
        transferTask = Task {
            do {
                let url = try await FilesAPI.download(self.client, uuid: self.uuid, path: entry.path, name: entry.displayName)
                self.shareItem = FilesShareItem(url: url)
            } catch is CancellationError {
            } catch {
                self.operationError = error.localizedDescription
            }
            self.transfer = nil
            self.transferTask = nil
        }
    }

    func upload(_ urls: [URL]) {
        guard !urls.isEmpty, !path.isEmpty else { return }
        guard transferTask == nil else {
            operationError = String(localized: "已有传输任务正在进行")
            return
        }
        let directory = path
        transferTask = Task {
            for (offset, url) in urls.enumerated() {
                if Task.isCancelled { break }
                let name = url.lastPathComponent
                self.transfer = FilesTransfer(kind: .upload, name: name, fraction: 0, index: offset + 1, count: urls.count)
                let scoped = url.startAccessingSecurityScopedResource()
                defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                do {
                    try await FilesAPI.upload(self.client, uuid: self.uuid, fileURL: url, to: FilesPath.join(directory, name)) { [weak self] sent, total in
                        self?.transfer?.sent = sent
                        self?.transfer?.total = total
                        self?.transfer?.fraction = total > 0 ? Double(sent) / Double(total) : 1
                    }
                } catch is CancellationError {
                    break
                } catch {
                    self.operationError = "\(name)：\(error.localizedDescription)"
                    break
                }
            }
            self.transfer = nil
            self.transferTask = nil
            if self.path == directory { await self.load(directory) }
        }
    }

    func cancelTransfer() {
        transferTask?.cancel()
    }
}
