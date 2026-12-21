import 'package:flutter/widgets.dart';
import 'package:xterm/xterm.dart' as xterm;

/// 终端固定使用深色配色，与应用主题无关（对应 Swift 版 TerminalTheme.swift）。
abstract final class TerminalColors {
  static const background = Color(0xFF111216);
  static const foreground = Color(0xFFD9DEE3);
  static const caret = Color(0xFF5CDB8F);
  static const chrome = Color(0xFF1B1C21);
  static const key = Color(0xFF30333C);
  static const accent = caret;
  static const secondary = Color(0x99D9DEE3);
  static const border = Color(0x40D9DEE3);
  static const warning = Color(0xFFFF8A80);

  /// 等宽字体：iOS 用 Menlo，安卓回退到系统 monospace
  static const monoFamily = 'Menlo';
  static const monoFallback = ['monospace', 'Roboto Mono', 'Courier New', 'Noto Sans Mono CJK SC'];

  static const xtermTheme = xterm.TerminalTheme(
    cursor: caret,
    selection: Color(0x665CDB8F),
    foreground: foreground,
    background: background,
    black: Color(0XFF000000),
    red: Color(0XFFCD3131),
    green: Color(0XFF0DBC79),
    yellow: Color(0XFFE5E510),
    blue: Color(0XFF2472C8),
    magenta: Color(0XFFBC3FBC),
    cyan: Color(0XFF11A8CD),
    white: Color(0XFFE5E5E5),
    brightBlack: Color(0XFF666666),
    brightRed: Color(0XFFF14C4C),
    brightGreen: Color(0XFF23D18B),
    brightYellow: Color(0XFFF5F543),
    brightBlue: Color(0XFF3B8EEA),
    brightMagenta: Color(0XFFD670D6),
    brightCyan: Color(0XFF29B8DB),
    brightWhite: Color(0XFFFFFFFF),
    searchHitBackground: Color(0XFFFFFF2B),
    searchHitBackgroundCurrent: Color(0XFF31FF26),
    searchHitForeground: Color(0XFF000000),
  );

  static TextStyle mono(double size, {Color color = foreground, FontWeight weight = FontWeight.w400}) => TextStyle(
        fontFamily: monoFamily,
        fontFamilyFallback: monoFallback,
        fontSize: size,
        color: color,
        fontWeight: weight,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
}

/// 字号范围（存 prefs：terminal.fontSize）
abstract final class TerminalFontSize {
  static const prefsKey = 'terminal.fontSize';
  static const defaultValue = 13.0;
  static const min = 9.0;
  static const max = 22.0;

  static double clamp(double value) => value.isNaN ? defaultValue : value.clamp(min, max).toDouble();
}
