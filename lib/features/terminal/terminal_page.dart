import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:xterm/xterm.dart';

import '../../api/komari_client.dart';
import '../../app/navigation.dart';
import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../models/node.dart';
import '../../native/terminal_keepalive.dart';
import '../../state/instances.dart';
import '../../state/providers.dart';
import '../../state/settings.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/status.dart';
import 'terminal_key_bar.dart';
import 'terminal_session.dart';
import 'terminal_snippets.dart';
import 'terminal_theme.dart';

/// 节点网页终端：xterm 渲染，协议与官方网页面板一致（见 terminal_session.dart）。
/// 移植自 Komari/Features/Terminal/TerminalScreen.swift。
class TerminalPage extends ConsumerStatefulWidget {
  const TerminalPage({super.key, required this.node});

  final Node node;

  @override
  ConsumerState<TerminalPage> createState() => _TerminalPageState();
}

class _TerminalPageState extends ConsumerState<TerminalPage> with WidgetsBindingObserver {
  TerminalSession? _session;
  late final TerminalSnippetStore _snippets;
  final _controller = TerminalController();
  final _focusNode = FocusNode();
  final _viewKey = GlobalKey<TerminalViewState>();
  double _fontSize = TerminalFontSize.defaultValue;
  bool _activated = false;

  /// 通过“断开并保留会话”离开：关闭页面时不结束会话
  bool _detached = false;

  (int, ColorStyle)? _themeKey;
  ThemeData? _theme;

  /// 硬件键盘快捷键：不占用 Ctrl+A / Ctrl+V（终端里分别是行首与字面输入），复制用 Ctrl+Shift+C 或 ⌘C。
  /// 粘贴在 [_handleKeyEvent] 里处理，好走统一的换行转换。
  static final _shortcuts = <ShortcutActivator, Intent>{
    const SingleActivator(LogicalKeyboardKey.keyC, control: true, shift: true): CopySelectionTextIntent.copy,
    const SingleActivator(LogicalKeyboardKey.keyC, meta: true): CopySelectionTextIntent.copy,
    const SingleActivator(LogicalKeyboardKey.keyA, meta: true): const SelectAllTextIntent(SelectionChangedCause.keyboard),
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final prefs = ref.read(prefsProvider);
    try {
      _fontSize = TerminalFontSize.clamp(prefs.getDouble(TerminalFontSize.prefsKey) ?? TerminalFontSize.defaultValue);
    } catch (_) {}
    _snippets = TerminalSnippetStore(prefs);
    final client = ref.read(clientProvider);
    if (client != null && client.isAdmin) {
      _session = TerminalSession(client: client, node: widget.node)
        ..onTwoFactorRequired = _askTwoFactor
        ..onRecoverableFound = _askRecoverable
        ..onFocusKeyboard = _autoFocus
        ..onUnauthorized = _handleUnauthorized
        ..tmuxPrefixByte = prefs.getString(_tmuxPrefixKey) == 'a' ? 0x01 : 0x02
        ..addListener(_syncKeepAlive);
    }
  }

  static const _tmuxPrefixKey = 'terminal.tmuxPrefix';

  // MARK: - tmux
  //
  // 全部通过前缀键和 tmux 命令行（前缀 + :）完成，不依赖主控，原版 Komari 也能用。

  Future<void> _startTmux() async {
    final session = _session;
    if (session == null) return;
    final l10n = context.l10n;
    // 前台是 Codex 之类的程序时，这行命令会被当成输入发出去
    if (!session.atShell) {
      Dialogs.banner(l10n.tmuxNotAtShell(session.foregroundProcess ?? ''), level: BannerLevel.warning);
      return;
    }
    final name = await Dialogs.input(
      title: l10n.tmuxStartTitle,
      value: 'main',
      label: l10n.tmuxSessionName,
      hint: l10n.tmuxSessionNameHint,
      validator: (value) =>
          RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(value?.trim() ?? '') ? null : l10n.tmuxSessionNameInvalid,
    );
    if (name == null || !mounted) return;
    session.runSnippet('tmux new-session -A -s ${name.trim()}');
  }

  /// tmux 自己弹出输入行时（重命名、确认关闭）把软键盘叫出来
  void _tmuxKeys(String keys, {bool typing = false}) {
    _session?.sendTmuxKeys(keys);
    if (typing) _viewKey.currentState?.requestKeyboard();
  }

  void _setTmuxPrefix(int byte) {
    final session = _session;
    if (session == null || session.tmuxPrefixByte == byte) return;
    setState(() => session.tmuxPrefixByte = byte);
    unawaited(ref.read(prefsProvider).setString(_tmuxPrefixKey, byte == 0x01 ? 'a' : 'b'));
  }

  List<PopupMenuItem> _tmuxMenu() {
    final l10n = context.l10n;
    final prefix = _session?.tmuxPrefixByte ?? 0x02;
    return [
      PopupMenuItem(label: l10n.tmuxStart, glyph: AppGlyphs.add, onPressed: () => unawaited(_startTmux())),
      PopupMenuItem(
        label: l10n.tmuxSession,
        glyph: AppGlyphs.layers,
        subItems: [
          PopupMenuItem(label: l10n.tmuxSwitchSession, onPressed: () => _tmuxKeys('s')),
          PopupMenuItem(label: l10n.tmuxRenameSession, onPressed: () => _tmuxKeys(r'$', typing: true)),
          PopupMenuItem(label: l10n.tmuxDetach, onPressed: () => _tmuxKeys('d')),
        ],
      ),
      PopupMenuItem(
        label: l10n.tmuxWindow,
        glyph: AppGlyphs.appsList,
        subItems: [
          PopupMenuItem(label: l10n.tmuxNewWindow, onPressed: () => _tmuxKeys('c')),
          PopupMenuItem(label: l10n.tmuxPrevWindow, onPressed: () => _tmuxKeys('p')),
          PopupMenuItem(label: l10n.tmuxNextWindow, onPressed: () => _tmuxKeys('n')),
          PopupMenuItem(label: l10n.tmuxRenameWindow, onPressed: () => _tmuxKeys(',', typing: true)),
          PopupMenuItem(label: l10n.tmuxCloseWindow, danger: true, onPressed: () => _tmuxKeys('&', typing: true)),
        ],
      ),
      PopupMenuItem(
        label: l10n.tmuxPane,
        glyph: AppGlyphs.split,
        subItems: [
          PopupMenuItem(label: l10n.tmuxSplitRight, onPressed: () => _tmuxKeys('%')),
          PopupMenuItem(label: l10n.tmuxSplitDown, onPressed: () => _tmuxKeys('"')),
          PopupMenuItem(label: l10n.tmuxNextPane, onPressed: () => _tmuxKeys('o')),
          PopupMenuItem(label: l10n.tmuxZoomPane, onPressed: () => _tmuxKeys('z')),
          PopupMenuItem(label: l10n.tmuxClosePane, danger: true, onPressed: () => _tmuxKeys('x', typing: true)),
        ],
      ),
      PopupMenuItem(label: l10n.tmuxScroll, glyph: AppGlyphs.arrowUp, onPressed: () => _tmuxKeys('[')),
      PopupMenuItem(
        label: l10n.tmuxMouse,
        glyph: AppGlyphs.status,
        detail: l10n.tmuxMouseHint,
        onPressed: () => _session?.runTmuxCommand('set -g mouse on'),
      ),
      PopupMenuItem(
        label: l10n.tmuxPrefix,
        glyph: AppGlyphs.keyboard,
        detail: prefix == 0x01 ? 'Ctrl+A' : 'Ctrl+B',
        subItems: [
          PopupMenuItem(label: 'Ctrl+B', checked: prefix == 0x02, onPressed: () => _setTmuxPrefix(0x02)),
          PopupMenuItem(label: 'Ctrl+A', checked: prefix == 0x01, onPressed: () => _setTmuxPrefix(0x01)),
        ],
      ),
    ];
  }

  // MARK: - 双指缩放字号

  final _pointers = <int, Offset>{};
  double? _pinchDistance;
  double _pinchFontSize = TerminalFontSize.defaultValue;

  double get _pointerSpread {
    final points = _pointers.values.toList();
    return (points[0] - points[1]).distance;
  }

  void _onPointerDown(PointerDownEvent event) {
    _pointers[event.pointer] = event.position;
    if (_pointers.length == 2) {
      _pinchDistance = _pointerSpread;
      _pinchFontSize = _fontSize;
    }
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (!_pointers.containsKey(event.pointer)) return;
    _pointers[event.pointer] = event.position;
    final start = _pinchDistance;
    if (_pointers.length != 2 || start == null || start < 20) return;
    // 每半号一档，免得手指抖动时反复重排
    _setFontSize((_pinchFontSize * _pointerSpread / start * 2).round() / 2);
  }

  void _onPointerEnd(PointerEvent event) {
    _pointers.remove(event.pointer);
    if (_pointers.length < 2) _pinchDistance = null;
  }

  /// A live session keeps the app alive in the background (see
  /// [TerminalKeepAlive]); an ended one, or leaving the page, lets go.
  void _syncKeepAlive() {
    final session = _session;
    if (!mounted || session == null) return;
    if (session.hasSession && !_detached) {
      final l10n = context.l10n;
      TerminalKeepAlive.hold(
        this,
        widget.node.displayName,
        channel: l10n.terminalKeepAliveChannel,
        title: l10n.terminalKeepAliveTitle,
      );
    } else {
      TerminalKeepAlive.release(this);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final session = _session;
    if (session == null) return;
    session.l10n = context.l10n;
    if (!_activated) {
      _activated = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) session.activate();
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        _session?.appResumed();
      case AppLifecycleState.hidden || AppLifecycleState.paused:
        _session?.appPaused();
      default:
        break;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    TerminalKeepAlive.release(this);
    _session?.removeListener(_syncKeepAlive);
    // 关闭页面时正常结束会话；“断开并保留会话”离开的保留在主控，下次进入可以恢复
    _session?.close(terminate: !_detached);
    _snippets.dispose();
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  // MARK: - 会话回调

  Future<String?> _askTwoFactor(String? hint) async {
    if (!mounted) return null;
    return Dialogs.show<String>(child: _TwoFactorDialog(message: hint ?? context.l10n.terminalTwoFactorMessage));
  }

  Future<TerminalRecoverChoice?> _askRecoverable(String message) async {
    if (!mounted) return null;
    return Dialogs.show<TerminalRecoverChoice>(
      child: Builder(builder: (context) {
        final l10n = context.l10n;
        void choose(TerminalRecoverChoice choice) => Navigator.of(context).pop(choice);
        return AlertDialog(
          title: l10n.terminalRecoverableTitle,
          actions: [
            TextButton(onPressed: () => choose(TerminalRecoverChoice.startNew), child: Text(l10n.terminalNewSession)),
            TextButton(
              onPressed: () => choose(TerminalRecoverChoice.terminateAndStartNew),
              child: Text(l10n.terminalEndOldAndNew, style: TextStyle(color: context.colorScheme.error)),
            ),
            TextButton(onPressed: () => choose(TerminalRecoverChoice.resume), child: Text(l10n.terminalResume)),
          ],
          child: Text(message),
        );
      }),
    );
  }

  void _autoFocus() {
    if (!mounted) return;
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) return;
    _viewKey.currentState?.requestKeyboard();
  }

  void _handleUnauthorized() {
    if (!mounted) return;
    unawaited(ref.read(instancesProvider.notifier).handleUnauthorized());
  }

  // MARK: - 用户操作

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent || event.logicalKey != LogicalKeyboardKey.keyV) return KeyEventResult.ignored;
    final keyboard = HardwareKeyboard.instance;
    if (!keyboard.isMetaPressed && !(keyboard.isControlPressed && keyboard.isShiftPressed)) {
      return KeyEventResult.ignored;
    }
    unawaited(_paste());
    return KeyEventResult.handled;
  }

  void _toggleKeyboard() {
    final view = _viewKey.currentState;
    if (view == null) return;
    // 页面 body 的 MediaQuery 已去掉键盘高度，这里看窗口本身的 viewInsets
    if (View.of(context).viewInsets.bottom > 0 && view.hasInputConnection) {
      view.closeKeyboard();
    } else {
      view.requestKeyboard();
    }
  }

  void _setFontSize(double value) {
    final size = TerminalFontSize.clamp(value);
    if (size == _fontSize) return;
    setState(() => _fontSize = size);
    unawaited(ref.read(prefsProvider).setDouble(TerminalFontSize.prefsKey, size));
  }

  Future<void> _copySelection() async {
    final session = _session;
    final selection = _controller.selection;
    if (session == null || selection == null) return;
    final text = session.terminal.buffer.getText(selection);
    _controller.clearSelection();
    if (text.trim().isNotEmpty) await Dialogs.copy(text);
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;
    if (text == null || text.isEmpty || !mounted) return;
    // Every line of a multi-line paste can run as a command: ask first, so a
    // stray clipboard doesn't execute on a server.
    final lines = text.trimRight().split(RegExp(r'\r\n|\r|\n')).length;
    if (lines > 1) {
      final l10n = context.l10n;
      final ok = await Dialogs.confirm(
        title: l10n.terminalPasteTitle,
        message: l10n.terminalPasteMessage(lines),
        confirmText: l10n.paste,
      );
      if (!ok || !mounted) return;
    }
    _controller.clearSelection();
    _session?.paste(text);
  }

  void _selectAll() {
    final session = _session;
    if (session == null) return;
    final buffer = session.terminal.buffer;
    if (buffer.height == 0) return;
    _controller.setSelection(
      buffer.createAnchor(0, 0),
      buffer.createAnchor(session.terminal.viewWidth, buffer.height - 1),
      mode: SelectionMode.line,
    );
  }

  Future<void> _confirmEnd() async {
    final l10n = context.l10n;
    final ok = await Dialogs.confirm(
      title: l10n.terminalEndConfirmTitle,
      message: l10n.terminalEndConfirmMessage,
      confirmText: l10n.terminalEndSession,
      destructive: true,
    );
    if (ok) _session?.endSession();
  }

  void _detach() {
    _detached = true;
    TerminalKeepAlive.release(this);
    _session?.suspend();
    unawaited(Navigator.of(context).maybePop());
  }

  void _openSnippets() {
    unawaited(pushPage<void>(context, TerminalSnippetsPage(store: _snippets, onRun: _runSnippet)));
  }

  void _runSnippet(TerminalSnippet snippet) => _session?.runSnippet(snippet.command);

  List<PopupMenuItem> _snippetMenu() {
    final l10n = context.l10n;
    final list = _snippets.value;
    return [
      if (list.isEmpty)
        PopupMenuItem(label: l10n.terminalNoSnippets)
      else
        for (final snippet in list) PopupMenuItem(label: snippet.title, onPressed: () => _runSnippet(snippet)),
      PopupMenuItem(
        label: l10n.terminalManageSnippets,
        glyph: AppGlyphs.edit,
        section: const PopupMenuSection(),
        onPressed: _openSnippets,
      ),
    ];
  }

  List<PopupMenuItem> _fontMenu() {
    final l10n = context.l10n;
    final size = _fontSize;
    return [
      PopupMenuItem(
        label: l10n.terminalFontIncrease,
        glyph: AppGlyphs.add,
        section: PopupMenuSection(title: l10n.terminalFontSizeValue(size.round())),
        onPressed: size >= TerminalFontSize.max ? null : () => _setFontSize(size + 1),
      ),
      PopupMenuItem(
        label: l10n.terminalFontDecrease,
        glyph: AppGlyphs.remove,
        onPressed: size <= TerminalFontSize.min ? null : () => _setFontSize(size - 1),
      ),
      PopupMenuItem(
        label: l10n.terminalFontReset,
        glyph: AppGlyphs.reset,
        onPressed: size == TerminalFontSize.defaultValue ? null : () => _setFontSize(TerminalFontSize.defaultValue),
      ),
    ];
  }

  ThemeData _darkTheme(AppSettings settings) {
    final key = (settings.seedColor, settings.colorStyle);
    final cached = _theme;
    if (cached != null && _themeKey == key) return cached;
    _themeKey = key;
    return _theme = ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: Color(settings.seedColor),
        brightness: Brightness.dark,
        style: settings.colorStyle,
      ),
    );
  }

  // MARK: - 界面

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final session = _session;
    if (session == null) {
      return Scaffold(
        title: widget.node.displayName,
        body: EmptyView(
          label: l10n.permissionDenied,
          description: l10n.terminalAdminRequired,
          illustration: NullStatusIllustration.permission,
        ),
      );
    }

    // 重新登录后换用新凭据（同一个面板）
    ref.listen<KomariClient?>(clientProvider, (_, next) {
      if (next != null && next.isAdmin && next.instance.id == session.client.instance.id) session.client = next;
    });

    final settings = ref.watch(settingsProvider);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Theme(
        data: _darkTheme(settings),
        child: ListenableBuilder(
          listenable: session,
          child: _buildBody(session),
          builder: (context, body) => Scaffold(
            title: widget.node.displayName,
            backgroundColor: TerminalColors.background,
            header: _StatusStrip(session: session),
            iconActions: [
              IconButtonData(glyph: AppGlyphs.refresh, tooltip: l10n.terminalReconnect, onPressed: session.reconnect),
              IconButtonData(glyph: AppGlyphs.code, tooltip: l10n.terminalSnippets, onPressed: null, menuItems: _snippetMenu),
              IconButtonData(glyph: AppGlyphs.textSize, tooltip: l10n.terminalFontSize, onPressed: null, menuItems: _fontMenu),
              IconButtonData(glyph: AppGlyphs.layers, tooltip: l10n.tmuxMenu, onPressed: null, menuItems: _tmuxMenu),
            ],
            menuItems: [
              PopupMenuItem(label: l10n.paste, glyph: AppGlyphs.paste, onPressed: _paste),
              PopupMenuItem(label: l10n.selectAll, glyph: AppGlyphs.selectAll, onPressed: _selectAll),
              PopupMenuItem(
                label: l10n.terminalDetach,
                glyph: AppGlyphs.link,
                section: const PopupMenuSection(),
                onPressed: session.hasSession ? _detach : null,
              ),
              PopupMenuItem(
                label: l10n.terminalEndSession,
                glyph: AppGlyphs.power,
                danger: true,
                onPressed: session.hasSession ? _confirmEnd : null,
              ),
            ],
            body: body!,
          ),
        ),
      ),
    );
  }

  Widget _buildBody(TerminalSession session) {
    final l10n = context.l10n;
    return Column(children: [
      Expanded(
        child: SafeArea(
          top: false,
          bottom: false,
          child: Stack(children: [
            Positioned.fill(
              // TerminalView 会把 MediaQuery 的 padding 当作内边距，这里已经由页面处理过
              child: MediaQuery.removePadding(
                context: context,
                removeTop: true,
                removeBottom: true,
                removeLeft: true,
                removeRight: true,
                child: Listener(
                  onPointerDown: _onPointerDown,
                  onPointerMove: _onPointerMove,
                  onPointerUp: _onPointerEnd,
                  onPointerCancel: _onPointerEnd,
                  child: TerminalView(
                  session.terminal,
                  key: _viewKey,
                  // 软键盘滑出时每帧都会改变高度：等尺寸稳定再调整，
                  // 免得 Codex、Claude Code 这类全屏程序跟着重绘十几次
                  resizeDebounce: const Duration(milliseconds: 150),
                  controller: _controller,
                  focusNode: _focusNode,
                  theme: TerminalColors.xtermTheme,
                  textStyle: TerminalStyle(fontSize: _fontSize),
                  textScaler: TextScaler.noScaling,
                  padding: const EdgeInsets.fromLTRB(4, 2, 2, 0),
                  keyboardAppearance: Brightness.dark,
                  deleteDetection: true,
                  shortcuts: _shortcuts,
                  onKeyEvent: _handleKeyEvent,
                ),
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: ListenableBuilder(
                listenable: _controller,
                builder: (context, _) => _controller.selection == null
                    ? const SizedBox.shrink()
                    : _SelectionBar(
                        copyLabel: l10n.copy,
                        pasteLabel: l10n.paste,
                        onCopy: _copySelection,
                        onPaste: _paste,
                        onClear: _controller.clearSelection,
                        closeLabel: l10n.close,
                      ),
              ),
            ),
            Positioned.fill(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: ListenableBuilder(
                  listenable: session,
                  builder: (context, _) => _PhaseOverlay(session: session),
                ),
              ),
            ),
          ]),
        ),
      ),
      TerminalKeyBar(session: session, onToggleKeyboard: _toggleKeyboard),
    ]);
  }
}

/// 顶部状态条：连接状态、工作目录 / 前台进程、心跳延迟
class _StatusStrip extends StatelessWidget {
  const _StatusStrip({required this.session});

  final TerminalSession session;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final phase = session.phase;
    final (label, color) = switch (phase.kind) {
      TerminalPhaseKind.idle || TerminalPhaseKind.connecting => (l10n.terminalStatusConnecting, const Color(0xFFFF9F0A)),
      TerminalPhaseKind.waitingAgent => (l10n.terminalStatusWaiting, const Color(0xFFFF9F0A)),
      TerminalPhaseKind.connected => (l10n.terminalStatusConnected, const Color(0xFF30D158)),
      TerminalPhaseKind.reconnecting => (l10n.terminalStatusReconnecting, const Color(0xFFFF9F0A)),
      TerminalPhaseKind.disconnected => (l10n.terminalStatusDisconnected, const Color(0xFF8E8E93)),
      TerminalPhaseKind.ended => (l10n.terminalStatusEnded, const Color(0xFF8E8E93)),
      TerminalPhaseKind.failed => (l10n.terminalStatusFailed, const Color(0xFFFF453A)),
    };
    final detail = session.detailText;
    final latency = session.latencyMs;
    final style = TerminalColors.mono(12, color: TerminalColors.secondary);
    return Container(
      width: double.infinity,
      color: TerminalColors.chrome,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      child: SafeArea(
        top: false,
        bottom: false,
        child: Row(children: [
          Container(width: 7, height: 7, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 8),
          Text(label, style: style.copyWith(color: TerminalColors.foreground)),
          const SizedBox(width: 8),
          if (detail != null) Expanded(child: _HeadEllipsisText(detail, style: style)) else const Spacer(),
          if (latency != null) ...[
            const SizedBox(width: 8),
            Text('$latency ms', style: style),
          ],
        ]),
      ),
    );
  }
}

/// 单行文本，放不下时省略开头（路径的结尾更有用）
class _HeadEllipsisText extends StatelessWidget {
  const _HeadEllipsisText(this.text, {required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        maxLines: 1,
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      var shown = text;
      if (painter.width > constraints.maxWidth) {
        final runes = text.runes.toList();
        var low = 0;
        var high = runes.length;
        while (low < high) {
          final mid = (low + high + 1) >> 1;
          painter
            ..text = TextSpan(text: '…${String.fromCharCodes(runes, runes.length - mid)}', style: style)
            ..layout();
          if (painter.width <= constraints.maxWidth) {
            low = mid;
          } else {
            high = mid - 1;
          }
        }
        shown = '…${String.fromCharCodes(runes, runes.length - low)}';
      }
      painter.dispose();
      return Text(shown, style: style, maxLines: 1, softWrap: false, overflow: TextOverflow.clip, textAlign: TextAlign.end);
    });
  }
}

/// 连接中 / 等待被控端 / 重连中的提示，以及断开、结束、失败时的说明与操作按钮
class _PhaseOverlay extends StatelessWidget {
  const _PhaseOverlay({required this.session});

  final TerminalSession session;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final phase = session.phase;
    return switch (phase.kind) {
      TerminalPhaseKind.idle || TerminalPhaseKind.connecting => _ProgressCapsule(text: l10n.terminalConnectingHint),
      TerminalPhaseKind.waitingAgent => _ProgressCapsule(text: l10n.terminalWaitingAgentHint),
      TerminalPhaseKind.reconnecting => _ProgressCapsule(text: l10n.terminalReconnectingHint(phase.attempt)),
      TerminalPhaseKind.connected => const SizedBox.shrink(),
      TerminalPhaseKind.disconnected => _NoticeCard(
          message: phase.message,
          warning: true,
          action: l10n.terminalReconnect,
          glyph: AppGlyphs.refresh,
          onPressed: session.reconnect,
        ),
      TerminalPhaseKind.ended => _NoticeCard(
          message: phase.message,
          warning: false,
          action: l10n.terminalNewSession,
          glyph: AppGlyphs.add,
          onPressed: session.reconnect,
        ),
      TerminalPhaseKind.failed => _NoticeCard(
          message: phase.message,
          warning: true,
          action: l10n.retry,
          glyph: AppGlyphs.refresh,
          onPressed: session.reconnect,
        ),
    };
  }
}

class _ProgressCapsule extends StatelessWidget {
  const _ProgressCapsule({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 14, left: 16, right: 16),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: TerminalColors.chrome.withValues(alpha: 0.95),
            borderRadius: BorderRadius.circular(100),
            border: Border.all(color: TerminalColors.border),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const ActivityIndicator(size: 14, color: TerminalColors.foreground),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  text,
                  style: AppTextStyle.footnote.of(context).copyWith(color: TerminalColors.foreground),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard({
    required this.message,
    required this.warning,
    required this.action,
    required this.glyph,
    required this.onPressed,
  });

  final String message;
  final bool warning;
  final String action;
  final Glyph glyph;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final color = warning ? TerminalColors.warning : TerminalColors.foreground;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 460),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: TerminalColors.chrome.withValues(alpha: 0.97),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: TerminalColors.border),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: GlyphIcon(warning ? AppGlyphs.warning : AppGlyphs.checkCircle, size: 16, color: color),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(message, style: AppTextStyle.footnote.of(context).copyWith(color: color)),
                  ),
                ]),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: onPressed,
                  icon: GlyphIcon(glyph),
                  label: Text(action),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 选中文字后出现在右上角的小工具条：复制、粘贴、取消选择
class _SelectionBar extends StatelessWidget {
  const _SelectionBar({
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
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          item(label: copyLabel, onTap: onCopy, child: Text(copyLabel, style: textStyle)),
          Container(width: 1, height: 18, color: TerminalColors.border),
          item(label: pasteLabel, onTap: onPaste, child: Text(pasteLabel, style: textStyle)),
          Container(width: 1, height: 18, color: TerminalColors.border),
          item(
            label: closeLabel,
            onTap: onClear,
            child: const GlyphIcon(AppGlyphs.close, size: 14, color: TerminalColors.foreground),
          ),
        ]),
      ),
    );
  }
}

/// 打开新会话时输入两步验证码
class _TwoFactorDialog extends StatefulWidget {
  const _TwoFactorDialog({required this.message});

  final String message;

  @override
  State<_TwoFactorDialog> createState() => _TwoFactorDialogState();
}

class _TwoFactorDialogState extends State<_TwoFactorDialog> {
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _submit() => Navigator.of(context).pop(_code.text);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: l10n.terminalTwoFactorTitle,
      hasFields: true,
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.cancel)),
        TextButton(onPressed: _submit, child: Text(l10n.terminalConnect)),
      ],
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Text(widget.message),
          TextField(
            controller: _code,
            autofocus: true,
            keyboardType: TextInputType.number,
            autofillHints: const [AutofillHints.oneTimeCode],
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(hintText: l10n.terminalTwoFactorPlaceholder),
          ),
        ],
      ),
    );
  }
}
