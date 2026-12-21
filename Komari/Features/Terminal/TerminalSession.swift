import Foundation
import Observation

// 终端 WebSocket 协议与网页端一致（komari-web/src/pages/terminal/TerminalSession.tsx，
// 服务端定义见 komari/web/api/terminal/control.go）：
//   - GET /api/admin/client/:uuid/terminal 升级为 WebSocket
//   - 新建会话：shell_integration=1、keepalive_seconds、client_id，需要时带 2fa_code
//   - 重新附着：request_id + client_id（不需要两步验证）
//   - 二进制帧 = 终端输入输出；文本帧 = JSON 控制消息 {type: ...}
//       服务端 → 客户端：assigned{request_id} / ready / heartbeat{id} / abort / meta{meta} / terminate
//       客户端 → 服务端：resize{cols, rows} / heartbeat{id} / terminate
//   - 非 JSON 或没有 type 的文本帧按终端输出处理，不认识的 type 忽略。

/// 终端连接阶段
enum TerminalConnectionPhase: Equatable {
    case idle
    case connecting
    /// WebSocket 已建立（收到 assigned），等待被控端附着（ready）
    case waitingAgent
    case connected
    /// 意外断开后自动重连中（第 n 次）
    case reconnecting(Int)
    /// 已断开，但主控仍保留会话，可以用 request_id 重新附着
    case disconnected(String)
    /// 会话已终止（terminate），重新连接会新建会话
    case ended(String)
    case failed(String)
}

/// admin:listRecoverableTerminalSessions 的结果项（komari/web/api/terminal/recoverable.go RecoverableSession）
struct TerminalRecoverableSession: Decodable, Hashable, Sendable {
    var request_id: String
    var uuid: String
    var agent_connected: Bool?
}

/// 需要遵循应用光标模式（DECCKM）的导航键，交给 SwiftTerm 生成序列
enum TerminalCursorKey {
    case up, down, left, right, home, end

    /// 带修饰键时 CSI 1;<mod><final> 的结尾字节
    var finalByte: UInt8 {
        switch self {
        case .up: return 0x41    // A
        case .down: return 0x42  // B
        case .right: return 0x43 // C
        case .left: return 0x44  // D
        case .home: return 0x48  // H
        case .end: return 0x46   // F
        }
    }
}

/// 辅助键栏上的按键
enum TerminalBarKey: Hashable, Identifiable {
    case esc, tab, ctrl, alt, left, up, down, right, home, end, pageUp, pageDown
    case text(String)

    var id: String {
        switch self {
        case let .text(value): return "text:" + value
        default: return String(describing: self)
        }
    }
}

/// 会话与 SwiftTerm 视图之间的桥（实现见 TerminalSurface.swift，本文件不引入 SwiftTerm）
@MainActor
protocol TerminalSurfaceLink: AnyObject {
    func feed(_ bytes: [UInt8])
    func sendCursorKey(_ key: TerminalCursorKey)
    func focusKeyboard()
    func toggleKeyboard()
}

/// 一个节点的网页终端会话：WebSocket 连接、控制消息、重连与两步验证。
@MainActor
@Observable
final class TerminalSession {
    static let keepaliveSeconds = 1800
    static let heartbeatInterval: UInt64 = 10_000_000_000
    static let maxAutoRetries = 5

    let client: KomariClient
    let node: Node

    private(set) var phase: TerminalConnectionPhase = .idle
    private(set) var requestID: String?
    private(set) var latencyMs: Int?
    private(set) var title = ""
    private(set) var workingDirectory: String?
    private(set) var foregroundProcess: String?

    /// 粘滞修饰键（辅助键栏的 Ctrl / Alt），作用于下一个输入的字符
    var ctrlLatched = false
    var altLatched = false

    var showTwoFactorPrompt = false
    private(set) var twoFactorHint: String?

    var showRecoverablePrompt = false
    private(set) var recoverableSessions: [TerminalRecoverableSession] = []

    @ObservationIgnored weak var surface: (any TerminalSurfaceLink)?

    private let clientID = UUID().uuidString.lowercased()

    @ObservationIgnored private var socket: URLSessionWebSocketTask?
    @ObservationIgnored private var socketAssigned = false
    @ObservationIgnored private var agentReady = false
    @ObservationIgnored private var receivedOutput = false
    @ObservationIgnored private var terminated = false
    @ObservationIgnored private var isActive = false
    @ObservationIgnored private var generation = 0
    @ObservationIgnored private var receiveTask: Task<Void, Never>?
    @ObservationIgnored private var heartbeatTask: Task<Void, Never>?
    @ObservationIgnored private var retryTask: Task<Void, Never>?
    @ObservationIgnored private var retryAttempt = 0
    @ObservationIgnored private var pendingOTP: String?
    @ObservationIgnored private var twoFactorEnabled: Bool?
    @ObservationIgnored private var cols = 80
    @ObservationIgnored private var rows = 24
    @ObservationIgnored private var lastSentSize: (cols: Int, rows: Int)?
    @ObservationIgnored private var heartbeatSeq = 0
    @ObservationIgnored private var pendingHeartbeats: [String: TimeInterval] = [:]
    @ObservationIgnored private var pendingOutput: [[UInt8]] = []
    @ObservationIgnored private var hasWrittenOutput = false
    @ObservationIgnored private var didAutoFocus = false

    init(client: KomariClient, node: Node) {
        self.client = client
        self.node = node
    }

    /// 有可以结束的会话（已分配 request_id 或连接仍在）
    var hasSession: Bool { requestID != nil || socket != nil }

    /// 状态栏显示的附加信息：工作目录 / 前台进程 / 终端标题
    var detailText: String? {
        if let workingDirectory, !workingDirectory.isEmpty { return workingDirectory }
        if let foregroundProcess, !foregroundProcess.isEmpty { return foregroundProcess }
        return title.isEmpty ? nil : title
    }

    var preferredRecoverable: TerminalRecoverableSession? {
        recoverableSessions.last(where: { $0.agent_connected == true }) ?? recoverableSessions.last
    }

    var recoverableMessage: String {
        let count = recoverableSessions.count
        let online = preferredRecoverable?.agent_connected == true
        if count > 1 {
            return online
                ? String(localized: "该节点有 \(count) 个断开的终端会话仍在主控保留，可以恢复最近的一个继续使用（被控端在线）。")
                : String(localized: "该节点有 \(count) 个断开的终端会话仍在主控保留，可以恢复最近的一个继续使用（被控端暂时离线）。")
        }
        return online
            ? String(localized: "该节点有一个断开的终端会话仍在主控保留，可以恢复继续使用（被控端在线）。")
            : String(localized: "该节点有一个断开的终端会话仍在主控保留，可以恢复继续使用（被控端暂时离线）。")
    }

    // MARK: - 生命周期

    /// 页面出现：首次进入时检查可恢复会话再连接；从后台/返回时重新附着。
    func activate() {
        isActive = true
        switch phase {
        case .idle:
            Task { await self.begin() }
        case .disconnected:
            if requestID != nil { reconnect() }
        default:
            break
        }
    }

    /// 页面消失：只关闭 WebSocket，不发送 terminate，主控会保留会话以便恢复。
    func suspend() {
        isActive = false
        cancelRetry()
        closeSocket(code: .goingAway)
        if terminated { return }
        if requestID != nil {
            phase = .disconnected(String(localized: "连接已关闭，会话仍保留在主控"))
        } else if phase == .connecting {
            phase = .idle
        }
    }

    /// App 回到前台：连接已断开时自动重新附着。
    func sceneDidBecomeActive() {
        guard isActive, requestID != nil, !terminated else { return }
        switch phase {
        case .disconnected:
            reconnect()
        default:
            break
        }
    }

    func attachSurface(_ link: any TerminalSurfaceLink) {
        surface = link
        let queued = pendingOutput
        pendingOutput = []
        for chunk in queued { link.feed(chunk) }
    }

    func detachSurface(_ link: any TerminalSurfaceLink) {
        if surface === link { surface = nil }
    }

    private func begin() async {
        guard client.isAdmin else {
            phase = .failed(String(localized: "终端需要管理员账号或带终端权限的 API Key"))
            return
        }
        phase = .connecting
        let token = generation
        let recoverable = await loadRecoverable()
        guard isActive, token == generation, phase == .connecting else { return }
        if recoverable.isEmpty {
            connect(reattach: nil)
        } else {
            recoverableSessions = recoverable
            showRecoverablePrompt = true
        }
    }

    private func loadRecoverable() async -> [TerminalRecoverableSession] {
        do {
            let list = try await client.call(
                "admin:listRecoverableTerminalSessions",
                ["uuid": node.uuid],
                as: [TerminalRecoverableSession].self
            )
            return list.filter { $0.uuid == node.uuid && !$0.request_id.isEmpty }
        } catch {
            // 旧版主控没有该方法或权限不足时直接新建会话
            return []
        }
    }

    // MARK: - 用户操作

    func resumeRecoverable() {
        guard let target = preferredRecoverable else {
            startNewSession()
            return
        }
        recoverableSessions = []
        requestID = target.request_id
        connect(reattach: target.request_id)
    }

    func startNewSession() {
        recoverableSessions = []
        requestID = nil
        connect(reattach: nil)
    }

    func terminateRecoverableAndStartNew() {
        let ids = recoverableSessions.map(\.request_id)
        recoverableSessions = []
        phase = .connecting
        Task {
            _ = try? await self.client.callJSON("admin:terminateTerminalSessions", ["request_ids": ids])
            guard self.isActive, self.phase == .connecting else { return }
            self.startNewSession()
        }
    }

    /// 重新连接：有 request_id 时重新附着原会话，会话已结束时新建会话。
    func reconnect() {
        isActive = true
        cancelRetry()
        retryAttempt = 0
        if case .ended = phase {
            requestID = nil
            clearTerminal()
        }
        connect(reattach: requestID)
    }

    /// 用户主动结束会话：发送 terminate 控制帧并关闭连接（不可恢复）。
    func endSession() {
        cancelRetry()
        let id = requestID
        if let task = socket, socketAssigned {
            generation += 1
            receiveTask?.cancel()
            receiveTask = nil
            stopHeartbeat()
            socket = nil
            socketAssigned = false
            if let text = Self.jsonText(["type": "terminate"]) {
                task.send(.string(text)) { _ in
                    task.cancel(with: .normalClosure, reason: nil)
                }
            } else {
                task.cancel(with: .normalClosure, reason: nil)
            }
        } else {
            closeSocket(code: .normalClosure)
            if let id {
                // 连接不在时用 RPC 兜底结束（与网页端关闭标签时的处理一致）
                let clientID = self.clientID
                Task {
                    _ = try? await self.client.callJSON(
                        "admin:terminateTerminalSessions",
                        ["request_id": id, "client_id": clientID]
                    )
                }
            }
        }
        terminated = true
        requestID = nil
        latencyMs = nil
        pendingHeartbeats.removeAll()
        writeNotice(String(localized: "会话已结束"))
        phase = .ended(String(localized: "会话已结束"))
    }

    func submitTwoFactorCode(_ raw: String) {
        let digits = String(raw.filter { $0.isASCII && $0.isNumber })
        guard digits.count == 6 else {
            twoFactorHint = String(localized: "请输入 6 位数字验证码")
            presentTwoFactorPrompt()
            return
        }
        twoFactorHint = nil
        pendingOTP = digits
        requestID = nil
        connect(reattach: nil)
    }

    func cancelTwoFactor() {
        pendingOTP = nil
        phase = .failed(String(localized: "需要两步验证码才能打开新的终端会话"))
    }

    func runSnippet(_ command: String) {
        let trimmed = command.trimmingCharacters(in: .newlines)
        guard !trimmed.isEmpty else { return }
        let normalized = trimmed
            .replacingOccurrences(of: "\r\n", with: "\r")
            .replacingOccurrences(of: "\n", with: "\r")
        sendInput(Array((normalized + "\r").utf8))
    }

    func toggleKeyboard() {
        surface?.toggleKeyboard()
    }

    // MARK: - 键盘输入

    /// SwiftTerm 产生的输入（软键盘、硬件键盘、终端应答）以及辅助键栏的字符键。
    func userTyped(_ bytes: [UInt8]) {
        sendInput(applyLatchedModifiers(bytes))
    }

    func press(_ key: TerminalBarKey) {
        switch key {
        case .ctrl: ctrlLatched.toggle()
        case .alt: altLatched.toggle()
        case .esc: userTyped([0x1b])
        case .tab: userTyped([0x09])
        case let .text(value): userTyped(Array(value.utf8))
        case .up: sendCursor(.up)
        case .down: sendCursor(.down)
        case .left: sendCursor(.left)
        case .right: sendCursor(.right)
        case .home: sendCursor(.home)
        case .end: sendCursor(.end)
        case .pageUp: sendTildeKey(5)
        case .pageDown: sendTildeKey(6)
        }
    }

    /// xterm 修饰键参数：1 + Alt(2) + Ctrl(4)
    private var modifierParameter: Int {
        1 + (altLatched ? 2 : 0) + (ctrlLatched ? 4 : 0)
    }

    private func clearLatches() {
        if ctrlLatched { ctrlLatched = false }
        if altLatched { altLatched = false }
    }

    private func sendCursor(_ key: TerminalCursorKey) {
        let modifier = modifierParameter
        if modifier > 1 {
            clearLatches()
            sendInput(Array("\u{1b}[1;\(modifier)".utf8) + [key.finalByte])
        } else if let surface {
            // 交给 SwiftTerm，按应用光标模式发送 CSI 或 SS3 序列
            surface.sendCursorKey(key)
        } else {
            sendInput([0x1b, 0x5b, key.finalByte])
        }
    }

    private func sendTildeKey(_ code: Int) {
        let modifier = modifierParameter
        clearLatches()
        let sequence = modifier > 1 ? "\u{1b}[\(code);\(modifier)~" : "\u{1b}[\(code)~"
        sendInput(Array(sequence.utf8))
    }

    /// 粘滞 Ctrl / Alt 只作用于单个字符：Ctrl 转成控制字符，Alt 前置 ESC。
    private func applyLatchedModifiers(_ bytes: [UInt8]) -> [UInt8] {
        guard ctrlLatched || altLatched else { return bytes }
        guard let text = String(bytes: bytes, encoding: .utf8), text.count == 1 else { return bytes }
        var output = bytes
        if ctrlLatched, output.count == 1, let mapped = Self.controlByte(for: output[0]) {
            output = [mapped]
        }
        if altLatched {
            output = [0x1b] + output
        }
        clearLatches()
        return output
    }

    static func controlByte(for byte: UInt8) -> UInt8? {
        switch byte {
        case 0x61...0x7a: return byte - 0x60   // a-z → ^A-^Z
        case 0x40...0x5f: return byte - 0x40   // @ A-Z [ \ ] ^ _
        case 0x20, 0x32: return 0x00           // 空格、2 → NUL
        case 0x33...0x37: return byte - 0x18   // 3-7 → ESC、FS、GS、RS、US
        case 0x2f: return 0x1f                 // / → US
        case 0x3f, 0x38: return 0x7f           // ?、8 → DEL
        default: return nil
        }
    }

    // MARK: - 尺寸

    func updateSize(cols: Int, rows: Int) {
        guard cols > 0, rows > 0 else { return }
        self.cols = cols
        self.rows = rows
        sendResize(force: false)
    }

    func updateTitle(_ value: String) {
        if title != value { title = value }
    }

    /// OSC 7 上报的工作目录（file://host/path）
    func updateDirectory(_ value: String?) {
        guard let value, !value.isEmpty else { return }
        if value.lowercased().hasPrefix("file://"), let url = URL(string: value) {
            let path = url.path
            workingDirectory = path.isEmpty ? value : path
        } else {
            workingDirectory = value
        }
    }

    private func sendResize(force: Bool) {
        guard socket != nil, socketAssigned else { return }
        if !force, let last = lastSentSize, last.cols == cols, last.rows == rows { return }
        lastSentSize = (cols, rows)
        sendControl(["type": "resize", "cols": cols, "rows": rows])
    }

    // MARK: - WebSocket

    private func connect(reattach reattachID: String?) {
        cancelRetry()
        closeSocket(code: .goingAway)
        terminated = false
        agentReady = false
        receivedOutput = false
        generation += 1
        let current = generation

        var query: [URLQueryItem] = []
        if let reattachID {
            // 重新附着由主控按会话所有者校验，不需要也不能复用两步验证码
            query.append(URLQueryItem(name: "request_id", value: reattachID))
        } else {
            if let pendingOTP {
                query.append(URLQueryItem(name: "2fa_code", value: pendingOTP))
            }
            query.append(URLQueryItem(name: "shell_integration", value: "1"))
            query.append(URLQueryItem(name: "keepalive_seconds", value: String(TerminalSession.keepaliveSeconds)))
        }
        query.append(URLQueryItem(name: "client_id", value: clientID))

        let request = client.webSocketRequest("/api/admin/client/\(node.uuid)/terminal", query: query)
        let task = client.session.webSocketTask(with: request)
        task.maximumMessageSize = 8 * 1024 * 1024
        socket = task
        if case .reconnecting = phase {
            // 保持“重连中”状态
        } else {
            phase = .connecting
        }
        task.resume()
        receiveTask = Task { [weak self] in
            await self?.receiveLoop(task: task, generation: current)
        }
    }

    private func receiveLoop(task: URLSessionWebSocketTask, generation current: Int) async {
        while true {
            let message: URLSessionWebSocketTask.Message
            do {
                message = try await task.receive()
            } catch {
                guard current == generation else { return }
                await handleFailure(task: task, error: error, generation: current)
                return
            }
            guard current == generation else { return }
            switch message {
            case let .data(data):
                handleOutput([UInt8](data))
            case let .string(text):
                handleText(text)
            @unknown default:
                break
            }
        }
    }

    private func handleText(_ text: String) {
        guard let data = text.data(using: .utf8),
              let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let type = object["type"] as? String, !type.isEmpty else {
            // 不是控制消息：按终端输出处理（与网页端一致）
            handleOutput(Array(text.utf8))
            return
        }
        switch type {
        case "assigned":
            // 会话已建立，记住 request_id，此后任何一侧掉线都能用它重连
            if let id = object["request_id"] as? String, !id.isEmpty { requestID = id }
            pendingOTP = nil
            twoFactorHint = nil
            markSocketOpen()
        case "ready":
            // 被控端就位，转发开始
            markSocketOpen()
            agentReady = true
            retryAttempt = 0
            phase = .connected
            sendResize(force: true)
            sendHeartbeat()
            autoFocusOnce()
        case "heartbeat":
            if let id = object["id"] as? String, let sentAt = pendingHeartbeats.removeValue(forKey: id) {
                let elapsed = (ProcessInfo.processInfo.systemUptime - sentAt) * 1000
                latencyMs = max(1, Int(elapsed.rounded()))
            }
        case "abort":
            // 被控端意外掉线：会话仍保留，等待它重新连上后再次 ready
            agentReady = false
            latencyMs = nil
            pendingHeartbeats.removeAll()
            phase = .waitingAgent
        case "meta":
            if let meta = object["meta"] as? [String: Any] { applyMeta(meta) }
        case "terminate":
            handleTerminate()
        default:
            // 未知控制消息：忽略
            break
        }
    }

    /// 收到 assigned（升级后的第一条消息）即视为连接建立：同步尺寸并开始心跳。
    private func markSocketOpen() {
        guard !socketAssigned else { return }
        socketAssigned = true
        lastSentSize = nil
        if !agentReady { phase = .waitingAgent }
        sendResize(force: true)
        startHeartbeat()
    }

    private func handleOutput(_ bytes: [UInt8]) {
        guard !bytes.isEmpty else { return }
        // 有输出说明被控端已附着
        if phase != .connected {
            agentReady = true
            retryAttempt = 0
            phase = .connected
            autoFocusOnce()
        }
        if !receivedOutput {
            receivedOutput = true
            scheduleResizeNudge()
        }
        hasWrittenOutput = true
        feed(bytes)
    }

    /// 与网页端一致：首帧输出 200ms 后再强制同步一次尺寸，让远端按实际大小重绘。
    private func scheduleResizeNudge() {
        let current = generation
        Task { [weak self] in
            try? await Task.sleep(nanoseconds: 200_000_000)
            guard let self, self.generation == current else { return }
            self.sendResize(force: true)
        }
    }

    private func applyMeta(_ meta: [String: Any]) {
        if let cwd = meta["cwd"] as? String, !cwd.isEmpty, workingDirectory != cwd {
            workingDirectory = cwd
        }
        if let process = meta["fg_process"] as? String {
            let value: String? = process.isEmpty ? nil : process
            if foregroundProcess != value { foregroundProcess = value }
        }
    }

    private func handleTerminate() {
        let message: String
        if !socketAssigned {
            message = String(localized: "会话已过期或已在其他设备打开")
        } else if !agentReady && !receivedOutput {
            message = String(localized: "被控端离线或拒绝了终端请求")
        } else {
            message = String(localized: "会话已结束")
        }
        terminated = true
        requestID = nil
        cancelRetry()
        closeSocket(code: .normalClosure)
        writeNotice(message)
        phase = .ended(message)
    }

    private func handleFailure(task: URLSessionWebSocketTask, error: Error, generation current: Int) async {
        let status = (task.response as? HTTPURLResponse)?.statusCode
        socket = nil
        socketAssigned = false
        lastSentSize = nil
        stopHeartbeat()
        latencyMs = nil
        pendingHeartbeats.removeAll()
        if terminated { return }

        switch status ?? 0 {
        case 400:
            phase = .failed(String(localized: "节点不存在"))
            return
        case 403:
            phase = .failed(String(localized: "没有终端权限"))
            return
        case 429:
            pendingOTP = nil
            phase = .failed(String(localized: "两步验证失败次数过多，请稍后再试"))
            return
        default:
            break
        }

        if requestID == nil {
            await handleHandshakeRejection(status: status, error: error, generation: current)
            return
        }
        if status == 401 {
            phase = .failed(KomariError.unauthorized.localizedDescription)
            return
        }
        // 主控仍保留会话：自动用 request_id 重新附着
        scheduleAutoReconnect(message: error.localizedDescription)
    }

    /// 新建会话在握手阶段被拒绝。主控对需要两步验证的新会话直接返回 401（AuthSensitive.go），
    /// 网页端据 /api/me 的 2fa_enabled 判断后提示输入验证码，这里用 common:getMe 的同名字段。
    private func handleHandshakeRejection(status: Int?, error: Error, generation current: Int) async {
        let usedCode = pendingOTP != nil
        pendingOTP = nil
        let badResponse = (error as? URLError)?.code == .badServerResponse
        if status == 401 || (status == nil && badResponse) {
            let needsCode = await isTwoFactorEnabled()
            guard current == generation, isActive else { return }
            if needsCode {
                twoFactorHint = usedCode ? String(localized: "验证码无效或已过期，请重新输入") : nil
                phase = .failed(String(localized: "需要两步验证码才能打开新的终端会话"))
                presentTwoFactorPrompt()
                return
            }
            if status == 401 {
                phase = .failed(KomariError.unauthorized.localizedDescription)
                return
            }
        }
        phase = .failed(error.localizedDescription)
    }

    private func isTwoFactorEnabled() async -> Bool {
        // API Key 免两步验证
        if client.instance.authMode == .apiKey { return false }
        if let twoFactorEnabled { return twoFactorEnabled }
        do {
            let me = try await client.callJSON("common:getMe")
            let enabled = me["2fa_enabled"]?.bool ?? false
            twoFactorEnabled = enabled
            return enabled
        } catch {
            return false
        }
    }

    private func presentTwoFactorPrompt() {
        // 等上一个弹窗完全收起后再弹出
        Task { [weak self] in
            try? await Task.sleep(nanoseconds: 350_000_000)
            guard let self, self.isActive else { return }
            self.showTwoFactorPrompt = true
        }
    }

    private func scheduleAutoReconnect(message: String) {
        guard isActive, let id = requestID, retryAttempt < TerminalSession.maxAutoRetries else {
            phase = .disconnected(message)
            return
        }
        retryAttempt += 1
        let attempt = retryAttempt
        phase = .reconnecting(attempt)
        let delay = min(pow(2.0, Double(attempt - 1)), 8.0)
        retryTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            guard !Task.isCancelled, let self, self.isActive, self.requestID == id else { return }
            self.connect(reattach: id)
        }
    }

    private func cancelRetry() {
        retryTask?.cancel()
        retryTask = nil
    }

    private func closeSocket(code: URLSessionWebSocketTask.CloseCode) {
        generation += 1
        receiveTask?.cancel()
        receiveTask = nil
        stopHeartbeat()
        socket?.cancel(with: code, reason: nil)
        socket = nil
        socketAssigned = false
        lastSentSize = nil
        pendingHeartbeats.removeAll()
        if latencyMs != nil { latencyMs = nil }
    }

    // MARK: - 心跳

    private func startHeartbeat() {
        heartbeatTask?.cancel()
        let current = generation
        heartbeatTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: TerminalSession.heartbeatInterval)
                guard !Task.isCancelled, let self, self.generation == current else { return }
                self.sendHeartbeat()
            }
        }
    }

    private func stopHeartbeat() {
        heartbeatTask?.cancel()
        heartbeatTask = nil
    }

    /// 心跳由客户端发起（{type: heartbeat, id}），被控端原样回送，用来计算往返延迟；
    /// 收到服务端的 heartbeat 不需要应答。另外发 WebSocket ping 保持连接活跃。
    private func sendHeartbeat() {
        guard let socket, socketAssigned else { return }
        heartbeatSeq += 1
        let id = String(heartbeatSeq)
        let now = ProcessInfo.processInfo.systemUptime
        pendingHeartbeats = pendingHeartbeats.filter { now - $0.value < 60 }
        pendingHeartbeats[id] = now
        sendControl(["type": "heartbeat", "id": id])
        socket.sendPing { _ in }
    }

    // MARK: - 发送

    private func sendInput(_ bytes: [UInt8]) {
        guard !bytes.isEmpty, let socket, socketAssigned else { return }
        socket.send(.data(Data(bytes))) { _ in }
    }

    private func sendControl(_ object: [String: Any]) {
        guard let socket, let text = Self.jsonText(object) else { return }
        socket.send(.string(text)) { _ in }
    }

    private static func jsonText(_ object: [String: Any]) -> String? {
        guard let data = try? JSONSerialization.data(withJSONObject: object) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    // MARK: - 终端输出

    private func feed(_ bytes: [UInt8]) {
        if let surface {
            surface.feed(bytes)
        } else {
            pendingOutput.append(bytes)
        }
    }

    private func writeNotice(_ message: String) {
        feed(Array("\r\n\u{1b}[0m\u{1b}[90m[\(message)]\u{1b}[0m\r\n".utf8))
    }

    /// 新建会话前清空屏幕与回滚缓冲
    private func clearTerminal() {
        guard hasWrittenOutput else { return }
        hasWrittenOutput = false
        feed(Array("\u{1b}[0m\u{1b}[2J\u{1b}[3J\u{1b}[H".utf8))
    }

    private func autoFocusOnce() {
        guard !didAutoFocus else { return }
        didAutoFocus = true
        surface?.focusKeyboard()
    }
}
