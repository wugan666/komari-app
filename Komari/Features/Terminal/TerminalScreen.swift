import SwiftUI

/// 节点网页终端：SwiftTerm 渲染，协议与官方网页面板一致（见 TerminalSession.swift）。
struct TerminalScreen: View {
    let client: KomariClient
    let node: Node

    @State private var session: TerminalSession
    @AppStorage("terminal.fontSize") private var fontSize: Double = TerminalTheme.defaultFontSize
    @AppStorage("terminal.snippets") private var snippetsStorage: String = "[]"
    @Environment(\.scenePhase) private var scenePhase

    @State private var twoFactorCode = ""
    @State private var showEndConfirm = false
    @State private var showSnippetManager = false

    init(client: KomariClient, node: Node) {
        self.client = client
        self.node = node
        _session = State(initialValue: TerminalSession(client: client, node: node))
    }

    private var effectiveFontSize: Double {
        TerminalTheme.clampedFontSize(fontSize)
    }

    var body: some View {
        VStack(spacing: 0) {
            TerminalStatusStrip(session: session)
            ZStack(alignment: .bottom) {
                TerminalSurface(session: session, fontSize: CGFloat(effectiveFontSize))
                    .padding(.leading, 4)
                    .padding(.trailing, 2)
                phaseOverlay
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(TerminalTheme.background)
            .alert("发现可恢复的会话", isPresented: $session.showRecoverablePrompt) {
                Button("恢复会话") { session.resumeRecoverable() }
                Button("结束旧会话并新建", role: .destructive) { session.terminateRecoverableAndStartNew() }
                Button("新建会话", role: .cancel) { session.startNewSession() }
            } message: {
                Text(verbatim: session.recoverableMessage)
            }
            TerminalKeyBar(session: session)
        }
        .background(TerminalTheme.background.ignoresSafeArea())
        .environment(\.colorScheme, .dark)
        .navigationTitle(Text(verbatim: node.displayName))
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(TerminalTheme.chrome, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .toolbar { toolbarContent }
        .onAppear { session.activate() }
        .onDisappear { session.suspend() }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active { session.sceneDidBecomeActive() }
        }
        .alert("需要两步验证", isPresented: $session.showTwoFactorPrompt) {
            TextField("6 位验证码", text: $twoFactorCode)
                .keyboardType(.numberPad)
                .textContentType(.oneTimeCode)
            Button("连接") {
                let code = twoFactorCode
                twoFactorCode = ""
                session.submitTwoFactorCode(code)
            }
            Button("取消", role: .cancel) {
                twoFactorCode = ""
                session.cancelTwoFactor()
            }
        } message: {
            if let hint = session.twoFactorHint {
                Text(verbatim: hint)
            } else {
                Text("打开新的终端会话需要输入两步验证码")
            }
        }
        .confirmationDialog("结束终端会话？", isPresented: $showEndConfirm, titleVisibility: .visible) {
            Button("结束会话", role: .destructive) { session.endSession() }
            Button("取消", role: .cancel) {}
        } message: {
            Text("远端 Shell 会被关闭，会话无法再恢复。直接返回则会保留会话，之后可以恢复。")
        }
        .sheet(isPresented: $showSnippetManager) {
            TerminalSnippetsSheet(storage: $snippetsStorage) { snippet in
                session.runSnippet(snippet.command)
            }
        }
    }

    // MARK: - 工具栏

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItemGroup(placement: .topBarTrailing) {
            Button {
                session.reconnect()
            } label: {
                Label("重新连接", systemImage: "arrow.clockwise")
            }
            snippetsMenu
            fontMenu
            Button(role: .destructive) {
                showEndConfirm = true
            } label: {
                Label("结束会话", systemImage: "power")
            }
            .disabled(!session.hasSession)
        }
    }

    private var snippetsMenu: some View {
        Menu {
            let snippets = TerminalSnippet.decode(snippetsStorage)
            if snippets.isEmpty {
                Text("还没有保存的命令")
            } else {
                ForEach(snippets) { snippet in
                    Button {
                        session.runSnippet(snippet.command)
                    } label: {
                        Text(verbatim: snippet.title)
                    }
                }
            }
            Divider()
            Button {
                showSnippetManager = true
            } label: {
                Label("管理命令片段", systemImage: "square.and.pencil")
            }
        } label: {
            Label("命令片段", systemImage: "text.badge.plus")
        }
    }

    private var fontMenu: some View {
        Menu {
            Text("字号 \(Int(effectiveFontSize))")
            Button {
                changeFont(by: 1)
            } label: {
                Label("增大字号", systemImage: "plus.magnifyingglass")
            }
            .disabled(effectiveFontSize >= TerminalTheme.maxFontSize)
            Button {
                changeFont(by: -1)
            } label: {
                Label("减小字号", systemImage: "minus.magnifyingglass")
            }
            .disabled(effectiveFontSize <= TerminalTheme.minFontSize)
            Button {
                fontSize = TerminalTheme.defaultFontSize
            } label: {
                Label("恢复默认字号", systemImage: "arrow.counterclockwise")
            }
        } label: {
            Label("字号", systemImage: "textformat.size")
        }
    }

    private func changeFont(by delta: Double) {
        fontSize = TerminalTheme.clampedFontSize(effectiveFontSize + delta)
    }

    // MARK: - 连接状态

    @ViewBuilder
    private var phaseOverlay: some View {
        switch session.phase {
        case .idle, .connecting:
            progressCapsule(Text("正在连接…"))
        case .waitingAgent:
            progressCapsule(Text("等待被控端连接…"))
        case let .reconnecting(attempt):
            progressCapsule(Text("连接中断，正在重连（第 \(attempt) 次）…"))
        case .connected:
            EmptyView()
        case let .disconnected(message):
            noticeCard(message: message, warning: true, actionTitle: "重新连接", systemImage: "arrow.clockwise")
        case let .ended(message):
            noticeCard(message: message, warning: false, actionTitle: "新建会话", systemImage: "plus")
        case let .failed(message):
            noticeCard(message: message, warning: true, actionTitle: "重试", systemImage: "arrow.clockwise")
        }
    }

    private func progressCapsule(_ text: Text) -> some View {
        HStack(spacing: 8) {
            ProgressView()
                .controlSize(.small)
                .tint(TerminalTheme.foreground)
            text
        }
        .font(.footnote)
        .foregroundStyle(TerminalTheme.foreground)
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(Capsule().fill(TerminalTheme.chrome.opacity(0.95)))
        .overlay(Capsule().stroke(TerminalTheme.secondary.opacity(0.25), lineWidth: 1))
        .padding(.bottom, 14)
        .allowsHitTesting(false)
    }

    private func noticeCard(message: String, warning: Bool, actionTitle: LocalizedStringKey, systemImage: String) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            if warning {
                ErrorBanner(message: message)
            } else {
                Label {
                    Text(verbatim: message)
                } icon: {
                    Image(systemName: "checkmark.circle")
                }
                .font(.footnote)
                .foregroundStyle(TerminalTheme.foreground)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            Button {
                session.reconnect()
            } label: {
                Label(actionTitle, systemImage: systemImage)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(TerminalTheme.accent)
            .foregroundStyle(Color.black)
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(TerminalTheme.chrome.opacity(0.97)))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(TerminalTheme.secondary.opacity(0.25), lineWidth: 1))
        .frame(maxWidth: 460)
        .padding(12)
    }
}

/// 顶部状态条：连接状态、工作目录 / 前台进程、心跳延迟
private struct TerminalStatusStrip: View {
    let session: TerminalSession

    var body: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(dotColor)
                .frame(width: 7, height: 7)
            statusText
                .foregroundStyle(TerminalTheme.foreground)
            Spacer(minLength: 8)
            if let detail = session.detailText {
                Text(verbatim: detail)
                    .lineLimit(1)
                    .truncationMode(.head)
            }
            if let latency = session.latencyMs {
                Text(verbatim: "\(latency) ms")
                    .monospacedDigit()
            }
        }
        .font(.caption.monospaced())
        .foregroundStyle(TerminalTheme.secondary)
        .padding(.horizontal, 12)
        .padding(.vertical, 5)
        .frame(maxWidth: .infinity)
        .background(TerminalTheme.chrome)
    }

    private var statusText: Text {
        switch session.phase {
        case .idle, .connecting: return Text("连接中")
        case .waitingAgent: return Text("等待被控端")
        case .connected: return Text("已连接")
        case .reconnecting: return Text("重连中")
        case .disconnected: return Text("已断开")
        case .ended: return Text("已结束")
        case .failed: return Text("连接失败")
        }
    }

    private var dotColor: Color {
        switch session.phase {
        case .connected: return .green
        case .idle, .connecting, .waitingAgent, .reconnecting: return .orange
        case .disconnected, .ended: return .gray
        case .failed: return .red
        }
    }
}
