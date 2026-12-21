import SwiftUI
import UIKit

/// 终端固定使用深色配色，与应用主题无关。
enum TerminalTheme {
    static let defaultFontSize: Double = 13
    static let minFontSize: Double = 9
    static let maxFontSize: Double = 22

    static func clampedFontSize(_ value: Double) -> Double {
        min(max(value, minFontSize), maxFontSize)
    }

    static func font(size: CGFloat) -> UIFont {
        UIFont.monospacedSystemFont(ofSize: size, weight: .regular)
    }

    static var uiBackground: UIColor { UIColor(red: 0.067, green: 0.071, blue: 0.086, alpha: 1) }
    static var uiForeground: UIColor { UIColor(red: 0.85, green: 0.87, blue: 0.89, alpha: 1) }
    static var uiCaret: UIColor { UIColor(red: 0.36, green: 0.86, blue: 0.56, alpha: 1) }
    static var uiChrome: UIColor { UIColor(red: 0.105, green: 0.11, blue: 0.13, alpha: 1) }
    static var uiKey: UIColor { UIColor(red: 0.19, green: 0.2, blue: 0.235, alpha: 1) }

    static var background: Color { Color(uiColor: uiBackground) }
    static var foreground: Color { Color(uiColor: uiForeground) }
    static var secondary: Color { Color(uiColor: uiForeground).opacity(0.6) }
    static var chrome: Color { Color(uiColor: uiChrome) }
    static var key: Color { Color(uiColor: uiKey) }
    static var accent: Color { Color(uiColor: uiCaret) }
}
