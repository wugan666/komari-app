import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../widgets/status.dart';
import '../manage/manage_widgets.dart';
import '../terminal/terminal_theme.dart';
import 'tmux_actions.dart';
import 'tmux_controller.dart';
import 'tmux_host.dart';
import 'tmux_model.dart';

/// tmux 可视化面板：服务器上的会话、窗口、窗格一目了然，点按即可接入、切换、分屏、放大、关闭，
/// 不用记前缀键。数据来自 [TmuxController] 的带外查询，页面打开期间持续刷新。
class TmuxPanelPage extends StatefulWidget {
  const TmuxPanelPage({super.key, required this.controller, required this.prefixByte, required this.onPrefix});

  final TmuxController controller;

  /// 辅助键栏“前缀键”发送的字节：0x02 = Ctrl+B，0x01 = Ctrl+A
  final int prefixByte;
  final ValueChanged<int> onPrefix;

  @override
  State<TmuxPanelPage> createState() => _TmuxPanelPageState();
}

class _TmuxPanelPageState extends State<TmuxPanelPage> {
  late int _prefix = widget.prefixByte;

  TmuxController get _controller => widget.controller;

  @override
  void initState() {
    super.initState();
    unawaited(_controller.refresh());
  }

  /// 接入、切换之后回到终端
  void _close() {
    if (mounted) Navigator.of(context).maybePop();
  }

  Future<void> _thenClose(Future<bool> action) async {
    if (await action) _close();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final snapshot = _controller.snapshot;
        final actions = TmuxActions(_controller, l10n);
        final ready = _controller.link == TmuxLink.ready;
        final installed = snapshot != null && snapshot.state != TmuxServerState.notInstalled;
        return Scaffold(
          title: 'tmux',
          iconActions: [
            if (ready)
              IconButtonData(
                glyph: AppGlyphs.refresh,
                tooltip: l10n.refresh,
                onPressed: () => unawaited(_controller.refresh()),
              ),
            if (ready && installed)
              IconButtonData(
                glyph: AppGlyphs.add,
                tooltip: l10n.tmuxNewSession,
                onPressed: () => unawaited(_thenClose(actions.newSession())),
              ),
          ],
          body: _body(context, actions, snapshot, ready: ready),
        );
      },
    );
  }

  Widget _body(BuildContext context, TmuxActions actions, TmuxSnapshot? snapshot, {required bool ready}) {
    final l10n = context.l10n;
    if (!ready) return EmptyView(label: l10n.sshTmuxNeedsConnection);
    if (snapshot == null) {
      final error = _controller.error;
      if (error == null) return const LoadingView();
      return ErrorView(error: actions.describeError(error), onRetry: () => unawaited(_controller.refresh()));
    }
    switch (snapshot.state) {
      case TmuxServerState.notInstalled:
        return EmptyView(label: l10n.tmuxNotInstalled, description: l10n.tmuxNotInstalledHint);
      case TmuxServerState.noSessions:
        return EmptyView(
          label: l10n.tmuxNoSessions,
          description: l10n.tmuxNoSessionsHint,
          action: FilledButton(
            onPressed: () => unawaited(_thenClose(actions.newSession())),
            child: Text(l10n.tmuxNewSession),
          ),
        );
      case TmuxServerState.running:
        break;
    }
    final current = snapshot.current;
    final window = current?.activeWindow;
    final error = _controller.error;
    // 当前会话排最前
    final sessions = [?current, ...snapshot.sessions.where((s) => s.id != current?.id)];
    return SectionsView(
      banner: error == null ? null : InlineNotice(message: actions.describeError(error)),
      children: [
        if (current != null && window != null) _windowSection(context, actions, window),
        for (final session in sessions) _sessionSection(context, actions, session, current: session.id == current?.id),
        _optionsSection(context, actions, snapshot),
      ],
    );
  }

  // MARK: - 当前窗口

  Widget _windowSection(BuildContext context, TmuxActions actions, TmuxWindow window) {
    final l10n = context.l10n;
    final pane = window.activePane;
    final many = window.panes.length > 1;
    final hidden = window.zoomed ? window.panes.length - 1 : 0;
    return generateSection(
      title: '${l10n.tmuxCurrentWindow} · ${window.index}: ${window.name}',
      items: [
        DecorationListItem(
          minVerticalPadding: 14,
          title: TmuxPaneMap(window: window, onSelect: (pane) => unawaited(actions.selectPane(pane))),
        ),
        if (pane != null)
          DecorationListItem(
            minVerticalPadding: 12,
            title: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                TonalButton(
                  glyph: AppGlyphs.split,
                  label: l10n.tmuxSplitRight,
                  onPressed: () => unawaited(actions.splitPane(pane, sideBySide: true)),
                ),
                TonalButton(
                  label: l10n.tmuxSplitDown,
                  onPressed: () => unawaited(actions.splitPane(pane, sideBySide: false)),
                ),
                if (many)
                  TonalButton(
                    label: window.zoomed ? l10n.tmuxZoomOut : l10n.tmuxZoomIn,
                    onPressed: () => unawaited(actions.zoomPane(pane)),
                  ),
                if (many && !window.zoomed)
                  TonalButton(label: l10n.tmuxLayout, onPressed: () => unawaited(actions.nextLayout(window))),
                TonalButton(
                  label: pane.inMode ? l10n.tmuxScrollExit : l10n.tmuxScrollEnter,
                  onPressed: () => unawaited(_thenClose(actions.toggleScroll(pane))),
                ),
                if (many) TonalButton(label: l10n.tmuxClosePane, onPressed: () => unawaited(actions.closePane(pane))),
              ],
            ),
          ),
      ],
      footer: hidden > 0
          ? l10n.tmuxZoomedHint(hidden)
          : many
          ? l10n.tmuxPaneMapHint
          : null,
    );
  }

  // MARK: - 会话与窗口

  Widget _sessionSection(BuildContext context, TmuxActions actions, TmuxSession session, {required bool current}) {
    final l10n = context.l10n;
    final title = current
        ? '${session.name} · ${l10n.tmuxSessionCurrent}'
        : session.attached > 0
        ? '${session.name} · ${l10n.tmuxAttachedElsewhere}'
        : session.name;
    return generateSection(
      title: title,
      actions: [
        IconButtonData(
          glyph: AppGlyphs.add,
          tooltip: l10n.tmuxNewWindow,
          onPressed: () => unawaited(_thenClose(actions.newWindow(session))),
        ),
        IconButtonData(
          glyph: AppGlyphs.moreCircle,
          tooltip: l10n.more,
          onPressed: null,
          menuItems: () => actions.sessionMenu(session, current: current, onOpened: _close),
        ),
      ],
      items: [
        for (final window in session.windows)
          _windowRow(context, actions, session, window, current: current && window.active),
      ],
    );
  }

  Widget _windowRow(
    BuildContext context,
    TmuxActions actions,
    TmuxSession session,
    TmuxWindow window, {
    required bool current,
  }) {
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    final pane = window.activePane;
    final details = [
      if (window.panes.length > 1) l10n.tmuxPaneCount(window.panes.length),
      if (pane != null && pane.command.isNotEmpty && pane.command != window.name) pane.command,
      if (pane != null && pane.folder.isNotEmpty) pane.folder,
      if (window.zoomed) l10n.tmuxZoomIn,
    ];
    return ListItem(
      key: ValueKey(window.id),
      leading: _IndexBadge(index: window.index, highlighted: current, marked: window.bell || window.activity),
      title: Text(window.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: details.isEmpty ? null : Text(details.join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          if (current) ManageBadge(l10n.tmuxCurrent, color: scheme.primary),
          PopupAnchor(
            targetBuilder: (open) => MinIconButtonTheme(
              child: IconButton(tooltip: l10n.more, icon: const GlyphIcon(AppGlyphs.moreCircle), onPressed: open),
            ),
            popupBuilder: (_) => PopupMenu(items: actions.windowMenu(window, current: current)),
          ),
        ],
      ),
      onTap: () => unawaited(_thenClose(actions.selectWindow(session, window))),
    );
  }

  // MARK: - 选项

  Widget _optionsSection(BuildContext context, TmuxActions actions, TmuxSnapshot snapshot) {
    final l10n = context.l10n;
    return generateSection(
      title: l10n.tmuxOptions,
      items: [
        ListItem.toggle(
          title: Text(l10n.tmuxMouseToggle),
          subtitle: Text(l10n.tmuxMouseHint),
          value: snapshot.mouse ?? false,
          onChanged: (value) => unawaited(actions.setMouse(value)),
        ),
        ListItem<int>.options(
          title: Text(l10n.tmuxPrefix),
          options: const [0x02, 0x01],
          value: _prefix,
          textBuilder: (byte) => byte == 0x01 ? 'Ctrl+A' : 'Ctrl+B',
          onChanged: (byte) {
            setState(() => _prefix = byte);
            widget.onPrefix(byte);
          },
        ),
        if (snapshot.attached)
          ActionRow(
            label: l10n.tmuxDetach,
            glyph: AppGlyphs.openExternal,
            onPressed: () => unawaited(_thenClose(actions.detach())),
          ),
      ],
    );
  }
}

/// 窗口序号；当前窗口用强调色，有响铃或新输出的带一个点
class _IndexBadge extends StatelessWidget {
  const _IndexBadge({required this.index, required this.highlighted, required this.marked});

  final int index;
  final bool highlighted;
  final bool marked;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final ink = highlighted ? scheme.onPrimary : scheme.onSurfaceVariant;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: highlighted ? scheme.primary : scheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            '$index',
            style: TerminalColors.mono(14, color: ink, weight: FontWeight.w700),
          ),
        ),
        if (marked)
          Positioned(
            right: -2,
            top: -2,
            child: Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: scheme.error, shape: BoxShape.circle),
            ),
          ),
      ],
    );
  }
}

/// 窗口里各窗格的位置示意图，按 tmux 报告的行列坐标等比缩放；点按一个窗格把焦点切过去。
/// 窗格放大时只画它一个（其余被遮住，tmux 仍报告它们原来的位置）。
class TmuxPaneMap extends StatelessWidget {
  const TmuxPaneMap({super.key, required this.window, required this.onSelect});

  final TmuxWindow window;
  final ValueChanged<TmuxPane> onSelect;

  @override
  Widget build(BuildContext context) {
    final active = window.activePane;
    final panes = window.zoomed && active != null ? [active] : window.panes;
    var cols = window.width;
    var rows = window.height;
    for (final pane in panes) {
      cols = math.max(cols, pane.left + pane.width);
      rows = math.max(rows, pane.top + pane.height);
    }
    if (panes.isEmpty || cols <= 0 || rows <= 0) return const SizedBox.shrink();
    // 终端一格的宽约为高的一半；过扁或过高的窗口收一收，免得图太矮或太占地方
    final aspect = (cols / (rows * 2.0)).clamp(1.0, 2.6);
    return AspectRatio(
      aspectRatio: aspect,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth / cols;
          final h = constraints.maxHeight / rows;
          return Stack(
            children: [
              for (final pane in panes)
                Positioned(
                  key: ValueKey(pane.id),
                  left: pane.left * w,
                  top: pane.top * h,
                  width: pane.width * w,
                  height: pane.height * h,
                  child: _PaneTile(pane: pane, onTap: () => onSelect(pane)),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _PaneTile extends StatelessWidget {
  const _PaneTile({required this.pane, required this.onTap});

  final TmuxPane pane;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final active = pane.active;
    final ink = active ? scheme.primary : scheme.onSurface;
    final muted = scheme.onSurfaceVariant;
    final command = pane.dead
        ? '✕'
        : pane.command.isEmpty
        ? '${pane.index}'
        : pane.command;
    return Semantics(
      button: true,
      selected: active,
      label: '${context.l10n.tmuxPane} ${pane.index} ${pane.command}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(1.5),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: active ? scheme.primary.withValues(alpha: 0.12) : scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: active ? scheme.primary : scheme.outlineVariant, width: active ? 1.6 : 1),
            ),
            child: ClipRect(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final height = constraints.maxHeight;
                  final narrow = constraints.maxWidth < 44;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (height >= 20)
                          Text(
                            narrow ? '${pane.index}' : '$command${pane.inMode ? ' ↕' : ''}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TerminalColors.mono(13, color: ink, weight: FontWeight.w700),
                          ),
                        if (height >= 44 && !narrow && pane.folder.isNotEmpty)
                          Text(
                            pane.folder,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TerminalColors.mono(11, color: muted),
                          ),
                        if (height >= 66 && !narrow)
                          Text(
                            '${pane.width}×${pane.height}',
                            maxLines: 1,
                            style: TerminalColors.mono(10, color: muted),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
