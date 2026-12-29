import 'package:flutter/widgets.dart';

import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../terminal/terminal_theme.dart';
import 'tmux_actions.dart';
import 'tmux_controller.dart';
import 'tmux_host.dart';
import 'tmux_model.dart';

/// 辅助键栏上面的一行 tmux 标签，识别到会话时自动出现，没有会话时不占地方：
///   - 终端已经在 tmux 里：当前会话 + 它的窗口，点按切换，点当前窗口出操作菜单，“+”新建窗口；
///   - 还没进 tmux：列出服务器上的会话，点一下接入。
/// 不抢焦点，点按时软键盘保持打开。
class TmuxStrip extends StatelessWidget {
  const TmuxStrip({super.key, required this.controller, required this.onOpenPanel});

  final TmuxController controller;

  /// 打开完整的 tmux 面板
  final VoidCallback onOpenPanel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final snapshot = controller.snapshot;
        if (controller.link != TmuxLink.ready ||
            snapshot == null ||
            snapshot.state != TmuxServerState.running ||
            snapshot.sessions.isEmpty) {
          return const SizedBox.shrink();
        }
        final current = snapshot.current;
        if (current == null && controller.stripHidden) return const SizedBox.shrink();
        final actions = TmuxActions(controller, context.l10n);
        return ExcludeFocus(
          child: ColoredBox(
            color: TerminalColors.chrome,
            child: SafeArea(
              top: false,
              bottom: false,
              child: SizedBox(
                height: 40,
                child: current != null
                    ? _AttachedRow(session: current, actions: actions, onOpenPanel: onOpenPanel)
                    : _SessionsRow(snapshot: snapshot, actions: actions, onOpenPanel: onOpenPanel),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// 已接入：会话名（点开面板）、窗口标签、新建窗口
class _AttachedRow extends StatelessWidget {
  const _AttachedRow({required this.session, required this.actions, required this.onOpenPanel});

  final TmuxSession session;
  final TmuxActions actions;
  final VoidCallback onOpenPanel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final windows = session.windows;
    return Row(
      children: [
        const SizedBox(width: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 128),
          child: _StripChip(
            semanticLabel: '${l10n.tmuxSession} ${session.name}',
            onTap: onOpenPanel,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 5,
              children: [
                const GlyphIcon(AppGlyphs.layers, size: 14),
                Flexible(child: Text(session.name, maxLines: 1, overflow: TextOverflow.ellipsis)),
                const GlyphIcon(AppGlyphs.caretDown, size: 10),
              ],
            ),
          ),
        ),
        Container(
          width: 1,
          height: 20,
          margin: const EdgeInsets.symmetric(horizontal: 8),
          color: TerminalColors.border,
        ),
        Expanded(
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(vertical: 6),
            itemCount: windows.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (context, index) {
              final window = windows[index];
              return _WindowChip(key: ValueKey(window.id), session: session, window: window, actions: actions);
            },
          ),
        ),
        const SizedBox(width: 6),
        _StripChip(
          semanticLabel: l10n.tmuxNewWindow,
          onTap: () => actions.newWindow(session),
          child: const GlyphIcon(AppGlyphs.add, size: 15),
        ),
        const SizedBox(width: 8),
      ],
    );
  }
}

/// 一个窗口：点按切换过去；已经是当前窗口时点按弹出窗口 / 窗格操作
class _WindowChip extends StatelessWidget {
  const _WindowChip({super.key, required this.session, required this.window, required this.actions});

  final TmuxSession session;
  final TmuxWindow window;
  final TmuxActions actions;

  @override
  Widget build(BuildContext context) {
    final flags = '${window.zoomed ? 'Z' : ''}${window.bell ? '!' : ''}${window.activity ? '#' : ''}';
    final label = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 5,
      children: [
        Text('${window.index}', style: const TextStyle(fontWeight: FontWeight.w700)),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 110),
          child: Text(window.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
        if (flags.isNotEmpty) Text(flags),
        if (window.active && window.panes.length > 1) Text('▪${window.panes.length}'),
      ],
    );
    final semantic = '${context.l10n.tmuxWindow} ${window.index} ${window.name}';
    if (!window.active) {
      return _StripChip(semanticLabel: semantic, onTap: () => actions.selectWindow(session, window), child: label);
    }
    return PopupAnchor(
      targetBuilder: (open) => _StripChip(semanticLabel: semantic, selected: true, onTap: open, child: label),
      popupBuilder: (_) => PopupMenu(items: actions.windowMenu(window, current: true)),
    );
  }
}

/// 未接入：服务器上的会话，点一下接入
class _SessionsRow extends StatelessWidget {
  const _SessionsRow({required this.snapshot, required this.actions, required this.onOpenPanel});

  final TmuxSnapshot snapshot;
  final TmuxActions actions;
  final VoidCallback onOpenPanel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final sessions = snapshot.sessions;
    return Row(
      children: [
        const SizedBox(width: 8),
        _StripChip(
          semanticLabel: l10n.tmuxMenu,
          onTap: onOpenPanel,
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 5,
            children: [GlyphIcon(AppGlyphs.layers, size: 14), Text('tmux')],
          ),
        ),
        Container(
          width: 1,
          height: 20,
          margin: const EdgeInsets.symmetric(horizontal: 8),
          color: TerminalColors.border,
        ),
        Expanded(
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(vertical: 6),
            itemCount: sessions.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (context, index) {
              final session = sessions[index];
              return _StripChip(
                key: ValueKey(session.id),
                semanticLabel: l10n.tmuxStripAttach(session.name),
                accent: true,
                onTap: () => actions.openSession(session),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 140),
                      child: Text(session.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                    Text(
                      '${session.windows.length}',
                      style: const TextStyle(color: TerminalColors.secondary, fontWeight: FontWeight.w400),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        Semantics(
          button: true,
          label: l10n.tmuxStripHide,
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: actions.controller.hideStrip,
            child: const SizedBox(
              width: 40,
              height: 40,
              child: Center(child: GlyphIcon(AppGlyphs.close, size: 14, color: TerminalColors.secondary)),
            ),
          ),
        ),
      ],
    );
  }
}

/// 标签栏上的一个按钮，样式与辅助键栏的按键一致
class _StripChip extends StatefulWidget {
  const _StripChip({
    super.key,
    required this.child,
    required this.semanticLabel,
    required this.onTap,
    this.selected = false,
    this.accent = false,
  });

  final Widget child;
  final String semanticLabel;
  final VoidCallback onTap;

  /// 当前窗口
  final bool selected;

  /// 用强调色描边：可以接入的会话
  final bool accent;

  @override
  State<_StripChip> createState() => _StripChipState();
}

class _StripChipState extends State<_StripChip> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;
    final foreground = selected ? const Color(0xFF000000) : TerminalColors.foreground;
    final background = selected
        ? TerminalColors.accent
        : _pressed
        ? Color.alphaBlend(const Color(0x33FFFFFF), TerminalColors.key)
        : TerminalColors.key;
    return Semantics(
      button: true,
      selected: selected,
      label: widget.semanticLabel,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 80),
          height: 28,
          constraints: const BoxConstraints(minWidth: 34),
          padding: const EdgeInsets.symmetric(horizontal: 9),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(7),
            border: widget.accent && !selected
                ? Border.all(color: TerminalColors.accent.withValues(alpha: 0.55))
                : null,
          ),
          // 宽度跟着内容走，不撑满所在的格子
          child: Center(
            widthFactor: 1,
            child: IconTheme.merge(
              data: IconThemeData(color: foreground, size: 14),
              child: DefaultTextStyle(
                style: TerminalColors.mono(13, color: foreground, weight: FontWeight.w500),
                child: widget.child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
