import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../widgets/dialogs.dart';
import 'tmux_controller.dart';
import 'tmux_model.dart';

/// 面板和标签栏共用的操作：需要时先问名字或确认，出错时用横幅说明。成功返回 true。
class TmuxActions {
  const TmuxActions(this.controller, this.l10n);

  final TmuxController controller;
  final AppLocalizations l10n;

  static final _sessionName = RegExp(r'^[A-Za-z0-9_][A-Za-z0-9_-]*$');

  String describe(TmuxActionException e) => switch (e.kind) {
    TmuxFailure.notAtShell => e.detail.isEmpty ? l10n.tmuxNotAtShellUnknown : l10n.tmuxNotAtShell(e.detail),
    TmuxFailure.unavailable => l10n.tmuxUnavailable,
    TmuxFailure.command => e.detail,
  };

  /// 查询失败的原因（面板上显示）
  String describeError(Object error) => error is TimeoutException ? l10n.tmuxTimeout : '$error';

  Future<bool> guard(Future<void> Function() action) async {
    try {
      await action();
      return true;
    } on TmuxActionException catch (e) {
      Dialogs.banner(describe(e), level: e.kind == TmuxFailure.notAtShell ? BannerLevel.warning : BannerLevel.error);
      return false;
    }
  }

  // MARK: - 会话

  Future<String?> _askSessionName({required String title, required String value}) async {
    final name = await Dialogs.input(
      title: title,
      value: value,
      label: l10n.tmuxSessionName,
      hint: l10n.tmuxSessionNameHint,
      validator: (text) => _sessionName.hasMatch(text?.trim() ?? '') ? null : l10n.tmuxSessionNameInvalid,
    );
    return name?.trim();
  }

  Future<bool> openSession(TmuxSession session, {TmuxWindow? window}) =>
      guard(() => controller.openSession(session, window: window));

  Future<bool> newSession() async {
    final taken = controller.snapshot?.sessions.any((s) => s.name == 'main') ?? false;
    final name = await _askSessionName(title: l10n.tmuxNewSession, value: taken ? '' : 'main');
    if (name == null) return false;
    return guard(() => controller.newSession(name));
  }

  Future<bool> renameSession(TmuxSession session) async {
    final name = await _askSessionName(title: l10n.tmuxRenameSession, value: session.name);
    if (name == null || name == session.name) return false;
    return guard(() => controller.renameSession(session, name));
  }

  Future<bool> killSession(TmuxSession session) async {
    final ok = await Dialogs.confirm(
      title: l10n.tmuxKillSession,
      message: l10n.tmuxKillSessionMessage(session.name, session.windows.length),
      confirmText: l10n.tmuxKillSession,
      destructive: true,
    );
    if (!ok) return false;
    return guard(() => controller.killSession(session));
  }

  Future<bool> detach() => guard(controller.detach);

  // MARK: - 窗口

  Future<bool> newWindow(TmuxSession session) => guard(() => controller.newWindow(session));

  Future<bool> selectWindow(TmuxSession session, TmuxWindow window) =>
      guard(() => controller.selectWindow(session, window));

  Future<bool> renameWindow(TmuxWindow window) async {
    final name = await Dialogs.input(
      title: l10n.tmuxRenameWindow,
      value: window.name,
      label: l10n.tmuxWindowName,
      validator: (text) {
        final value = text?.trim() ?? '';
        return value.isEmpty || value.startsWith('-') ? l10n.tmuxNameInvalid : null;
      },
    );
    final trimmed = name?.trim();
    if (trimmed == null || trimmed == window.name) return false;
    return guard(() => controller.renameWindow(window, trimmed));
  }

  Future<bool> closeWindow(TmuxWindow window) async {
    final ok = await Dialogs.confirm(
      title: l10n.tmuxCloseWindow,
      message: l10n.tmuxCloseWindowMessage('${window.index}: ${window.name}'),
      confirmText: l10n.tmuxCloseWindow,
      destructive: true,
    );
    if (!ok) return false;
    return guard(() => controller.killWindow(window));
  }

  Future<bool> nextLayout(TmuxWindow window) => guard(() => controller.nextLayout(window));

  // MARK: - 窗格

  Future<bool> selectPane(TmuxPane pane) => guard(() => controller.selectPane(pane));

  Future<bool> splitPane(TmuxPane pane, {required bool sideBySide}) =>
      guard(() => controller.splitPane(pane, sideBySide: sideBySide));

  Future<bool> zoomPane(TmuxPane pane) => guard(() => controller.zoomPane(pane));

  Future<bool> toggleScroll(TmuxPane pane) => guard(() => controller.toggleScroll(pane));

  Future<bool> closePane(TmuxPane pane) async {
    final ok = await Dialogs.confirm(
      title: l10n.tmuxClosePane,
      message: l10n.tmuxClosePaneMessage(pane.command.isEmpty ? 'shell' : pane.command),
      confirmText: l10n.tmuxClosePane,
      destructive: true,
    );
    if (!ok) return false;
    return guard(() => controller.killPane(pane));
  }

  Future<bool> setMouse(bool on) => guard(() => controller.setMouse(on));

  // MARK: - 菜单

  /// 窗口的操作菜单；[window] 是终端当前显示的窗口时带上窗格操作
  List<PopupMenuItem> windowMenu(TmuxWindow window, {required bool current}) {
    final pane = window.activePane;
    return [
      if (current && pane != null) ...[
        PopupMenuItem(
          label: l10n.tmuxSplitRight,
          glyph: AppGlyphs.split,
          onPressed: () => splitPane(pane, sideBySide: true),
        ),
        PopupMenuItem(label: l10n.tmuxSplitDown, onPressed: () => splitPane(pane, sideBySide: false)),
        if (window.panes.length > 1) ...[
          PopupMenuItem(label: window.zoomed ? l10n.tmuxZoomOut : l10n.tmuxZoomIn, onPressed: () => zoomPane(pane)),
          PopupMenuItem(label: l10n.tmuxLayout, onPressed: () => nextLayout(window)),
        ],
        PopupMenuItem(
          label: pane.inMode ? l10n.tmuxScrollExit : l10n.tmuxScrollEnter,
          glyph: AppGlyphs.arrowUp,
          onPressed: () => toggleScroll(pane),
        ),
        if (window.panes.length > 1)
          PopupMenuItem(label: l10n.tmuxClosePane, danger: true, onPressed: () => closePane(pane)),
      ],
      PopupMenuItem(
        label: l10n.tmuxRenameWindow,
        glyph: AppGlyphs.edit,
        section: current ? const PopupMenuSection() : null,
        onPressed: () => renameWindow(window),
      ),
      PopupMenuItem(
        label: l10n.tmuxCloseWindow,
        glyph: AppGlyphs.delete,
        danger: true,
        onPressed: () => closeWindow(window),
      ),
    ];
  }

  /// 会话的操作菜单；[onOpened] 在接入 / 切换成功后调用（面板据此返回终端）
  List<PopupMenuItem> sessionMenu(TmuxSession session, {required bool current, VoidCallback? onOpened}) {
    final attached = controller.snapshot?.attached ?? false;
    return [
      if (!current)
        PopupMenuItem(
          label: attached ? l10n.tmuxSwitchSession2 : l10n.tmuxAttachSession,
          glyph: AppGlyphs.link,
          onPressed: () async {
            if (await openSession(session)) onOpened?.call();
          },
        ),
      PopupMenuItem(label: l10n.tmuxNewWindow, glyph: AppGlyphs.add, onPressed: () => newWindow(session)),
      PopupMenuItem(label: l10n.tmuxRenameSession, glyph: AppGlyphs.edit, onPressed: () => renameSession(session)),
      if (current) PopupMenuItem(label: l10n.tmuxDetach, glyph: AppGlyphs.openExternal, onPressed: detach),
      PopupMenuItem(
        label: l10n.tmuxKillSession,
        glyph: AppGlyphs.delete,
        danger: true,
        section: const PopupMenuSection(),
        onPressed: () => killSession(session),
      ),
    ];
  }
}
