import 'package:flutter/widgets.dart';

import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import 'terminal_session.dart';
import 'terminal_theme.dart';

/// 键盘上方 / 屏幕底部的辅助键栏：Esc、Tab、粘滞 Ctrl/Alt、方向键、Home/End、PgUp/PgDn 与常用符号。
/// 按键不抢焦点，点按时终端的软键盘保持打开。
class TerminalKeyBar extends StatelessWidget {
  const TerminalKeyBar({super.key, required this.session, required this.onToggleKeyboard});

  final TerminalSession session;
  final VoidCallback onToggleKeyboard;

  static const keys = <TerminalBarKey>[
    TerminalBarKey.esc,
    TerminalBarKey.tab,
    TerminalBarKey.ctrl,
    TerminalBarKey.alt,
    TerminalBarKey.left,
    TerminalBarKey.up,
    TerminalBarKey.down,
    TerminalBarKey.right,
    TerminalBarKey.backTab,
    TerminalBarKey.newline,
    TerminalBarKey.tmuxPrefix,
    TerminalBarKey.home,
    TerminalBarKey.end,
    TerminalBarKey.pageUp,
    TerminalBarKey.pageDown,
    TerminalBarKey.text('|'),
    TerminalBarKey.text('~'),
    TerminalBarKey.text('/'),
    TerminalBarKey.text('-'),
  ];

  bool _isLatched(TerminalBarKey key) => switch (key.kind) {
        TerminalBarKeyKind.ctrl => session.ctrlLatched,
        TerminalBarKeyKind.alt => session.altLatched,
        _ => false,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ExcludeFocus(
      child: ColoredBox(
        color: TerminalColors.chrome,
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 46,
            child: Row(children: [
              Expanded(
                child: ListenableBuilder(
                  listenable: session,
                  builder: (context, _) => ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    itemCount: keys.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 6),
                    itemBuilder: (context, index) {
                      final key = keys[index];
                      return _KeyButton(
                        label: _label(key, l10n, session),
                        semanticLabel: _semanticLabel(l10n, key),
                        isOn: _isLatched(key),
                        onPressed: () => session.press(key),
                      );
                    },
                  ),
                ),
              ),
              Container(width: 1, height: 24, color: TerminalColors.border),
              Semantics(
                button: true,
                label: l10n.terminalToggleKeyboard,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onToggleKeyboard,
                  child: const SizedBox(
                    width: 50,
                    height: 46,
                    child: Center(child: GlyphIcon(AppGlyphs.keyboard, size: 20, color: TerminalColors.foreground)),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  static Widget _arrow(int quarterTurns) => RotatedBox(
        quarterTurns: quarterTurns,
        child: const GlyphIcon(AppGlyphs.arrowUp, size: 16),
      );

  static Widget _label(TerminalBarKey key, AppLocalizations l10n, TerminalSession session) => switch (key.kind) {
        TerminalBarKeyKind.up => _arrow(0),
        TerminalBarKeyKind.right => _arrow(1),
        TerminalBarKeyKind.down => _arrow(2),
        TerminalBarKeyKind.left => _arrow(3),
        TerminalBarKeyKind.newline => Text(l10n.terminalKeyNewline),
        TerminalBarKeyKind.tmuxPrefix => Text(session.tmuxPrefixByte == 0x01 ? 'tmux ^A' : 'tmux ^B'),
        _ => Text(_title(key)),
      };

  static String _title(TerminalBarKey key) => switch (key.kind) {
        TerminalBarKeyKind.esc => 'Esc',
        TerminalBarKeyKind.tab => 'Tab',
        TerminalBarKeyKind.backTab => '⇧Tab',
        TerminalBarKeyKind.newline => '↵',
        TerminalBarKeyKind.tmuxPrefix => 'tmux',
        TerminalBarKeyKind.ctrl => 'Ctrl',
        TerminalBarKeyKind.alt => 'Alt',
        TerminalBarKeyKind.home => 'Home',
        TerminalBarKeyKind.end => 'End',
        TerminalBarKeyKind.pageUp => 'PgUp',
        TerminalBarKeyKind.pageDown => 'PgDn',
        TerminalBarKeyKind.left => '←',
        TerminalBarKeyKind.up => '↑',
        TerminalBarKeyKind.down => '↓',
        TerminalBarKeyKind.right => '→',
        TerminalBarKeyKind.text => key.text,
      };

  static String _semanticLabel(AppLocalizations l10n, TerminalBarKey key) => switch (key.kind) {
        TerminalBarKeyKind.left => l10n.terminalKeyLeft,
        TerminalBarKeyKind.up => l10n.terminalKeyUp,
        TerminalBarKeyKind.down => l10n.terminalKeyDown,
        TerminalBarKeyKind.right => l10n.terminalKeyRight,
        TerminalBarKeyKind.ctrl => l10n.terminalKeyCtrl,
        TerminalBarKeyKind.alt => l10n.terminalKeyAlt,
        TerminalBarKeyKind.backTab => 'Shift+Tab',
        TerminalBarKeyKind.newline => l10n.terminalKeyNewline,
        TerminalBarKeyKind.tmuxPrefix => l10n.terminalKeyTmuxPrefix,
        _ => _title(key),
      };
}

class _KeyButton extends StatefulWidget {
  const _KeyButton({required this.label, required this.semanticLabel, required this.isOn, required this.onPressed});

  final Widget label;
  final String semanticLabel;
  final bool isOn;
  final VoidCallback onPressed;

  @override
  State<_KeyButton> createState() => _KeyButtonState();
}

class _KeyButtonState extends State<_KeyButton> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final isOn = widget.isOn;
    final foreground = isOn ? const Color(0xFF000000) : TerminalColors.foreground;
    final background = isOn
        ? TerminalColors.accent
        : _pressed
            ? Color.alphaBlend(const Color(0x33FFFFFF), TerminalColors.key)
            : TerminalColors.key;
    return Semantics(
      button: true,
      selected: isOn,
      label: widget.semanticLabel,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        onTap: widget.onPressed,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 80),
          constraints: const BoxConstraints(minWidth: 40),
          padding: const EdgeInsets.symmetric(horizontal: 9),
          alignment: Alignment.center,
          decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(7)),
          child: IconTheme.merge(
            data: IconThemeData(color: foreground, size: 16),
            child: DefaultTextStyle.merge(
              style: TerminalColors.mono(14, color: foreground, weight: FontWeight.w500),
              child: widget.label,
            ),
          ),
        ),
      ),
    );
  }
}
