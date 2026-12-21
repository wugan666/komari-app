import SwiftUI
import UIKit
import SwiftTerm

// 本文件是唯一引入 SwiftTerm 的地方：SwiftTerm 也导出了名为 Color / TerminalView 等类型，
// 与 SwiftUI 同时引入时不要在这里使用未限定的 Color。

/// 包装 SwiftTerm 的 UIKit 终端视图（SwiftTerm.TerminalView）。
struct TerminalSurface: UIViewRepresentable {
    let session: TerminalSession
    let fontSize: CGFloat

    func makeCoordinator() -> TerminalSurfaceCoordinator {
        TerminalSurfaceCoordinator(session: session)
    }

    func makeUIView(context: Context) -> SwiftTerm.TerminalView {
        let view = SwiftTerm.TerminalView(frame: .zero)
        view.terminalDelegate = context.coordinator
        view.font = TerminalTheme.font(size: fontSize)
        view.nativeForegroundColor = TerminalTheme.uiForeground
        view.nativeBackgroundColor = TerminalTheme.uiBackground
        view.backgroundColor = TerminalTheme.uiBackground
        view.caretColor = TerminalTheme.uiCaret
        view.keyboardAppearance = .dark
        view.overrideUserInterfaceStyle = .dark
        // 使用 SwiftUI 实现的辅助键栏，去掉 SwiftTerm 自带的键盘附件
        view.inputAccessoryView = nil
        context.coordinator.view = view
        session.attachSurface(context.coordinator)
        context.coordinator.scheduleInitialFocus()
        return view
    }

    func updateUIView(_ view: SwiftTerm.TerminalView, context: Context) {
        let coordinator = context.coordinator
        if coordinator.session !== session {
            coordinator.session.detachSurface(coordinator)
            coordinator.session = session
            session.attachSurface(coordinator)
        }
        if abs(view.font.pointSize - fontSize) > 0.01 {
            view.font = TerminalTheme.font(size: fontSize)
        }
    }

    static func dismantleUIView(_ view: SwiftTerm.TerminalView, coordinator: TerminalSurfaceCoordinator) {
        view.terminalDelegate = nil
        coordinator.session.detachSurface(coordinator)
        coordinator.view = nil
    }
}

/// SwiftTerm 的委托：用户输入、尺寸变化、标题与工作目录转给 TerminalSession；
/// 同时实现 TerminalSurfaceLink，让会话把输出喂给终端视图。
@MainActor
final class TerminalSurfaceCoordinator: TerminalViewDelegate, TerminalSurfaceLink {
    var session: TerminalSession
    weak var view: SwiftTerm.TerminalView?

    init(session: TerminalSession) {
        self.session = session
    }

    func scheduleInitialFocus() {
        // 等导航动画结束、视图进入窗口后再弹出键盘
        Task { [weak self] in
            try? await Task.sleep(nanoseconds: 450_000_000)
            self?.focusKeyboard()
        }
    }

    // MARK: - TerminalSurfaceLink

    func feed(_ bytes: [UInt8]) {
        guard let view, !bytes.isEmpty else { return }
        view.feed(byteArray: bytes[...])
    }

    func sendCursorKey(_ key: TerminalCursorKey) {
        guard let view else { return }
        switch key {
        case .up: view.sendKeyUp()
        case .down: view.sendKeyDown()
        case .left: view.sendKeyLeft()
        case .right: view.sendKeyRight()
        case .home: view.sendKeyHome()
        case .end: view.sendKeyEnd()
        }
    }

    func focusKeyboard() {
        guard let view, view.window != nil, !view.isFirstResponder else { return }
        _ = view.becomeFirstResponder()
    }

    func toggleKeyboard() {
        guard let view else { return }
        if view.isFirstResponder {
            _ = view.resignFirstResponder()
        } else {
            _ = view.becomeFirstResponder()
        }
    }

    // MARK: - TerminalViewDelegate（必需方法）

    func sizeChanged(source: SwiftTerm.TerminalView, newCols: Int, newRows: Int) {
        session.updateSize(cols: newCols, rows: newRows)
    }

    func setTerminalTitle(source: SwiftTerm.TerminalView, title: String) {
        session.updateTitle(title)
    }

    func hostCurrentDirectoryUpdate(source: SwiftTerm.TerminalView, directory: String?) {
        session.updateDirectory(directory)
    }

    func send(source: SwiftTerm.TerminalView, data: ArraySlice<UInt8>) {
        session.userTyped(Array(data))
    }

    func scrolled(source: SwiftTerm.TerminalView, position: Double) {}

    func rangeChanged(source: SwiftTerm.TerminalView, startY: Int, endY: Int) {}

    // MARK: - TerminalViewDelegate（可选）

    /// 点按终端里的链接：链接来自远端输出，不可信，只打开 http / https。
    func requestOpenLink(source: SwiftTerm.TerminalView, request: TerminalLinkRequest) {
        guard let url = URL(string: request.link),
              let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https" else { return }
        UIApplication.shared.open(url)
    }

    /// OSC 52 写剪贴板：与网页端一致，允许远端写入，但不允许读取（clipboardRead 保持默认 nil）。
    func clipboardCopy(source: SwiftTerm.TerminalView, content: Data) {
        guard let text = String(data: content, encoding: .utf8), !text.isEmpty else { return }
        UIPasteboard.general.string = text
    }
}
