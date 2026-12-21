import SwiftUI

/// 键盘上方 / 屏幕底部的辅助键栏：Esc、Tab、粘滞 Ctrl/Alt、方向键、Home/End、PgUp/PgDn 与常用符号。
struct TerminalKeyBar: View {
    let session: TerminalSession

    private static let keys: [TerminalBarKey] = [
        .esc, .tab, .ctrl, .alt,
        .left, .up, .down, .right,
        .home, .end, .pageUp, .pageDown,
        .text("|"), .text("~"), .text("/"), .text("-"),
    ]

    var body: some View {
        HStack(spacing: 0) {
            ScrollView(.horizontal) {
                HStack(spacing: 6) {
                    ForEach(TerminalKeyBar.keys) { key in
                        TerminalKeyButton(key: key, isOn: isLatched(key)) {
                            session.press(key)
                        }
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
            }
            .scrollIndicators(.hidden)

            Rectangle()
                .fill(TerminalTheme.secondary.opacity(0.35))
                .frame(width: 1, height: 24)

            Button {
                session.toggleKeyboard()
            } label: {
                Image(systemName: "keyboard.chevron.compact.down")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(TerminalTheme.foreground)
                    .frame(width: 46, height: 34)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("显示或隐藏键盘"))
        }
        .background(TerminalTheme.chrome.ignoresSafeArea(.container, edges: .bottom))
    }

    private func isLatched(_ key: TerminalBarKey) -> Bool {
        switch key {
        case .ctrl: return session.ctrlLatched
        case .alt: return session.altLatched
        default: return false
        }
    }
}

private struct TerminalKeyButton: View {
    let key: TerminalBarKey
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            label
                .font(.system(size: 14, weight: .medium, design: .monospaced))
                .foregroundStyle(isOn ? Color.black : TerminalTheme.foreground)
                .padding(.horizontal, 8)
                .frame(minWidth: 38, minHeight: 34)
                .background(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(isOn ? TerminalTheme.accent : TerminalTheme.key)
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityText)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    @ViewBuilder
    private var label: some View {
        switch key {
        case .left: Image(systemName: "arrow.left")
        case .up: Image(systemName: "arrow.up")
        case .down: Image(systemName: "arrow.down")
        case .right: Image(systemName: "arrow.right")
        default: Text(verbatim: title)
        }
    }

    private var title: String {
        switch key {
        case .esc: return "Esc"
        case .tab: return "Tab"
        case .ctrl: return "Ctrl"
        case .alt: return "Alt"
        case .home: return "Home"
        case .end: return "End"
        case .pageUp: return "PgUp"
        case .pageDown: return "PgDn"
        case .left: return "←"
        case .up: return "↑"
        case .down: return "↓"
        case .right: return "→"
        case let .text(value): return value
        }
    }

    private var accessibilityText: Text {
        switch key {
        case .left: return Text("左方向键")
        case .up: return Text("上方向键")
        case .down: return Text("下方向键")
        case .right: return Text("右方向键")
        case .ctrl: return Text("Ctrl（粘滞）")
        case .alt: return Text("Alt（粘滞）")
        default: return Text(verbatim: title)
        }
    }
}
