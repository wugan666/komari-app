import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../state/settings.dart';
import '../../widgets/dialogs.dart';
import 'terminal_input.dart';
import 'terminal_theme.dart';

/// tmux 前缀键设置（prefs: terminal.tmuxPrefix，'a' 为 Ctrl+A）
abstract final class TmuxPrefix {
  static const prefsKey = 'terminal.tmuxPrefix';

  static int load(SharedPreferences prefs) => prefs.getString(prefsKey) == 'a' ? 0x01 : 0x02;

  static Future<void> save(SharedPreferences prefs, int byte) => prefs.setString(prefsKey, byte == 0x01 ? 'a' : 'b');
}

/// 询问要新建或接入的 tmux 会话名，默认 main；取消返回 null
Future<String?> askTmuxSessionName(AppLocalizations l10n) async {
  final name = await Dialogs.input(
    title: l10n.tmuxStartTitle,
    value: 'main',
    label: l10n.tmuxSessionName,
    hint: l10n.tmuxSessionNameHint,
    validator: (value) =>
        RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(value?.trim() ?? '') ? null : l10n.tmuxSessionNameInvalid,
  );
  return name?.trim();
}

/// tmux 按键菜单：全部通过前缀键和 tmux 命令行（前缀 + :）完成，不需要被控端配合，原版 Komari 也能用。
/// 能自动识别 tmux 时用可视化面板（features/tmux），这个菜单只在识别不了时兜底；[notice] 说明为什么识别不了。
/// [requestKeyboard] 在 tmux 自己弹出输入行时（重命名、确认关闭）把软键盘叫出来。
List<PopupMenuItem> tmuxMenuItems({
  required AppLocalizations l10n,
  required TerminalInput input,
  required VoidCallback onStart,
  required VoidCallback requestKeyboard,
  required ValueChanged<int> onPrefix,
  String? notice,
}) {
  final prefix = input.tmuxPrefixByte;
  void keys(String keys, {bool typing = false}) {
    input.sendTmuxKeys(keys);
    if (typing) requestKeyboard();
  }

  return [
    if (notice != null)
      PopupMenuItem(
        label: l10n.tmuxLegacyTitle,
        subtitle: notice,
        glyph: AppGlyphs.info,
        onPressed: () => unawaited(Dialogs.alert(title: l10n.tmuxLegacyTitle, message: notice)),
      ),
    PopupMenuItem(
      label: l10n.tmuxStart,
      glyph: AppGlyphs.add,
      section: notice == null ? null : const PopupMenuSection(),
      onPressed: onStart,
    ),
    PopupMenuItem(
      label: l10n.tmuxSession,
      glyph: AppGlyphs.layers,
      subItems: [
        PopupMenuItem(label: l10n.tmuxSwitchSession, onPressed: () => keys('s')),
        PopupMenuItem(label: l10n.tmuxRenameSession, onPressed: () => keys(r'$', typing: true)),
        PopupMenuItem(label: l10n.tmuxDetach, onPressed: () => keys('d')),
      ],
    ),
    PopupMenuItem(
      label: l10n.tmuxWindow,
      glyph: AppGlyphs.appsList,
      subItems: [
        PopupMenuItem(label: l10n.tmuxNewWindow, onPressed: () => keys('c')),
        PopupMenuItem(label: l10n.tmuxPrevWindow, onPressed: () => keys('p')),
        PopupMenuItem(label: l10n.tmuxNextWindow, onPressed: () => keys('n')),
        PopupMenuItem(label: l10n.tmuxRenameWindow, onPressed: () => keys(',', typing: true)),
        PopupMenuItem(label: l10n.tmuxCloseWindow, danger: true, onPressed: () => keys('&', typing: true)),
      ],
    ),
    PopupMenuItem(
      label: l10n.tmuxPane,
      glyph: AppGlyphs.split,
      subItems: [
        PopupMenuItem(label: l10n.tmuxSplitRight, onPressed: () => keys('%')),
        PopupMenuItem(label: l10n.tmuxSplitDown, onPressed: () => keys('"')),
        PopupMenuItem(label: l10n.tmuxNextPane, onPressed: () => keys('o')),
        PopupMenuItem(label: l10n.tmuxZoomPane, onPressed: () => keys('z')),
        PopupMenuItem(label: l10n.tmuxClosePane, danger: true, onPressed: () => keys('x', typing: true)),
      ],
    ),
    PopupMenuItem(label: l10n.tmuxScroll, glyph: AppGlyphs.arrowUp, onPressed: () => keys('[')),
    PopupMenuItem(
      label: l10n.tmuxMouse,
      glyph: AppGlyphs.status,
      detail: l10n.tmuxMouseHint,
      onPressed: () => input.runTmuxCommand('set -g mouse on'),
    ),
    PopupMenuItem(
      label: l10n.tmuxPrefix,
      glyph: AppGlyphs.keyboard,
      detail: prefix == 0x01 ? 'Ctrl+A' : 'Ctrl+B',
      subItems: [
        PopupMenuItem(label: 'Ctrl+B', checked: prefix == 0x02, onPressed: () => onPrefix(0x02)),
        PopupMenuItem(label: 'Ctrl+A', checked: prefix == 0x01, onPressed: () => onPrefix(0x01)),
      ],
    ),
  ];
}

/// 字号菜单
List<PopupMenuItem> terminalFontMenu(AppLocalizations l10n, double size, ValueChanged<double> onChanged) {
  return [
    PopupMenuItem(
      label: l10n.terminalFontIncrease,
      glyph: AppGlyphs.add,
      section: PopupMenuSection(title: l10n.terminalFontSizeValue(size.round())),
      onPressed: size >= TerminalFontSize.max ? null : () => onChanged(size + 1),
    ),
    PopupMenuItem(
      label: l10n.terminalFontDecrease,
      glyph: AppGlyphs.remove,
      onPressed: size <= TerminalFontSize.min ? null : () => onChanged(size - 1),
    ),
    PopupMenuItem(
      label: l10n.terminalFontReset,
      glyph: AppGlyphs.reset,
      onPressed: size == TerminalFontSize.defaultValue ? null : () => onChanged(TerminalFontSize.defaultValue),
    ),
  ];
}

/// 双指缩放调整字号：每半号一档，免得手指抖动时反复重排。不参与手势竞争，单指滚动和选择照旧。
class TerminalPinchZoom extends StatefulWidget {
  const TerminalPinchZoom({super.key, required this.fontSize, required this.onChanged, required this.child});

  final double fontSize;
  final ValueChanged<double> onChanged;
  final Widget child;

  @override
  State<TerminalPinchZoom> createState() => _TerminalPinchZoomState();
}

class _TerminalPinchZoomState extends State<TerminalPinchZoom> {
  final _pointers = <int, Offset>{};
  double? _startDistance;
  double _startSize = TerminalFontSize.defaultValue;

  double get _spread {
    final points = _pointers.values.toList();
    return (points[0] - points[1]).distance;
  }

  void _down(PointerDownEvent event) {
    _pointers[event.pointer] = event.position;
    if (_pointers.length == 2) {
      _startDistance = _spread;
      _startSize = widget.fontSize;
    }
  }

  void _move(PointerMoveEvent event) {
    if (!_pointers.containsKey(event.pointer)) return;
    _pointers[event.pointer] = event.position;
    final start = _startDistance;
    if (_pointers.length != 2 || start == null || start < 20) return;
    final size = TerminalFontSize.clamp((_startSize * _spread / start * 2).round() / 2);
    if (size != widget.fontSize) widget.onChanged(size);
  }

  void _end(PointerEvent event) {
    _pointers.remove(event.pointer);
    if (_pointers.length < 2) _startDistance = null;
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: _down,
    onPointerMove: _move,
    onPointerUp: _end,
    onPointerCancel: _end,
    child: widget.child,
  );
}

/// 硬件键盘快捷键：不占用 Ctrl+A / Ctrl+V（终端里分别是行首与字面输入），复制用 Ctrl+Shift+C 或 ⌘C。
/// 粘贴由页面的 onKeyEvent 处理，好走统一的换行转换。
final terminalShortcuts = <ShortcutActivator, Intent>{
  const SingleActivator(LogicalKeyboardKey.keyC, control: true, shift: true): CopySelectionTextIntent.copy,
  const SingleActivator(LogicalKeyboardKey.keyC, meta: true): CopySelectionTextIntent.copy,
  const SingleActivator(LogicalKeyboardKey.keyA, meta: true): const SelectAllTextIntent(SelectionChangedCause.keyboard),
};

(int, ColorStyle)? _darkThemeKey;
ThemeData? _darkTheme;

/// 终端页面固定用深色主题，种子色跟随设置
ThemeData terminalDarkTheme(AppSettings settings) {
  final key = (settings.seedColor, settings.colorStyle);
  final cached = _darkTheme;
  if (cached != null && _darkThemeKey == key) return cached;
  _darkThemeKey = key;
  return _darkTheme = ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: Color(settings.seedColor),
      brightness: Brightness.dark,
      style: settings.colorStyle,
    ),
  );
}

/// 选中文字后出现在右上角的小工具条：复制、粘贴、取消选择
class TerminalSelectionBar extends StatelessWidget {
  const TerminalSelectionBar({
    super.key,
    required this.copyLabel,
    required this.pasteLabel,
    required this.closeLabel,
    required this.onCopy,
    required this.onPaste,
    required this.onClear,
  });

  final String copyLabel;
  final String pasteLabel;
  final String closeLabel;
  final VoidCallback onCopy;
  final VoidCallback onPaste;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    Widget item({required Widget child, required String label, required VoidCallback onTap}) => Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), child: child),
      ),
    );
    final textStyle = AppTextStyle.footnote.of(context, emphasized: true).copyWith(color: TerminalColors.foreground);
    return ExcludeFocus(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: TerminalColors.key,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: TerminalColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            item(
              label: copyLabel,
              onTap: onCopy,
              child: Text(copyLabel, style: textStyle),
            ),
            Container(width: 1, height: 18, color: TerminalColors.border),
            item(
              label: pasteLabel,
              onTap: onPaste,
              child: Text(pasteLabel, style: textStyle),
            ),
            Container(width: 1, height: 18, color: TerminalColors.border),
            item(
              label: closeLabel,
              onTap: onClear,
              child: const GlyphIcon(AppGlyphs.close, size: 14, color: TerminalColors.foreground),
            ),
          ],
        ),
      ),
    );
  }
}
