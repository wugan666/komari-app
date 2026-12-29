import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:xterm/xterm.dart';

import '../../app/navigation.dart';
import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../native/terminal_keepalive.dart';
import '../../state/providers.dart';
import '../../state/settings.dart';
import '../../widgets/dialogs.dart';
import '../terminal/terminal_key_bar.dart';
import '../terminal/terminal_search.dart';
import '../terminal/terminal_theme.dart';
import '../terminal/terminal_tools.dart';
import '../tmux/tmux_controller.dart';
import '../tmux/tmux_host.dart';
import '../tmux/tmux_panel_page.dart';
import '../tmux/tmux_strip.dart';
import 'ssh_keys_page.dart';
import 'ssh_shell.dart';
import 'ssh_store.dart';

/// 本地终端：打开是一个空白终端，输入 `ssh root@服务器IP` 就能连上任意服务器 / VPS，不经过 Komari 主控。
class SshTerminalPage extends ConsumerStatefulWidget {
  const SshTerminalPage({super.key, this.initialInput});

  /// 预先填在提示符后面的命令（不自动执行），如节点详情里的 `ssh root@1.2.3.4`
  final String? initialInput;

  @override
  ConsumerState<SshTerminalPage> createState() => _SshTerminalPageState();
}

class _SshTerminalPageState extends ConsumerState<SshTerminalPage> {
  late final SshShellSession _session;
  late final TmuxController _tmux;
  late final AppLifecycleListener _lifecycle;
  final _controller = TerminalController();
  final _focusNode = FocusNode();
  final _viewKey = GlobalKey<TerminalViewState>();
  final _scroll = ScrollController();
  late final TerminalSearch _search;
  double _fontSize = TerminalFontSize.defaultValue;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    final prefs = ref.read(prefsProvider);
    try {
      _fontSize = TerminalFontSize.clamp(prefs.getDouble(TerminalFontSize.prefsKey) ?? TerminalFontSize.defaultValue);
    } catch (_) {}
    _session = SshShellSession(prefs: prefs, keys: SshKeyStore.instance, knownHosts: SshKnownHostsStore(prefs))
      ..tmuxPrefixByte = TmuxPrefix.load(prefs)
      ..onExit = _exit
      ..onFocusKeyboard = _focusKeyboard
      ..addListener(_syncKeepAlive);
    _tmux = TmuxController(_session);
    // 切到后台时不再查询 tmux
    _lifecycle = AppLifecycleListener(
      onStateChange: (state) =>
          _tmux.active = state == AppLifecycleState.resumed || state == AppLifecycleState.inactive,
    );
    _search = TerminalSearch(
      terminal: _session.terminal,
      controller: _controller,
      scroll: _scroll,
      lineHeight: () => _viewKey.currentState?.renderTerminal.lineHeight,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _session.l10n = context.l10n;
    if (!_started) {
      _started = true;
      // 等终端按页面尺寸排好版再打印，提示符的折行计算才准
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _session.start(initialInput: widget.initialInput);
        _focusKeyboard();
      });
    }
  }

  @override
  void dispose() {
    TerminalKeepAlive.release(this);
    _session.removeListener(_syncKeepAlive);
    _lifecycle.dispose();
    _tmux.dispose();
    _session.knownHosts.dispose();
    _session.dispose();
    // The search's highlight leaves the controller first.
    _search.dispose();
    _controller.dispose();
    _scroll.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  /// 连着服务器时让 App 在后台保持运行（见 [TerminalKeepAlive]）
  void _syncKeepAlive() {
    if (!mounted) return;
    final target = _session.target;
    if (_session.phase != SshShellPhase.local && target != null) {
      final l10n = context.l10n;
      TerminalKeepAlive.hold(
        this,
        target.display,
        channel: l10n.terminalKeepAliveChannel,
        title: l10n.terminalKeepAliveTitle,
      );
    } else {
      TerminalKeepAlive.release(this);
    }
  }

  void _focusKeyboard() {
    if (!mounted) return;
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) return;
    _viewKey.currentState?.requestKeyboard();
  }

  void _exit() {
    if (mounted) unawaited(Navigator.of(context).maybePop());
  }

  Future<void> _confirmLeave() async {
    final l10n = context.l10n;
    final ok = await Dialogs.confirm(
      title: l10n.sshLeaveTitle,
      message: l10n.sshLeaveMessage,
      confirmText: l10n.sshDisconnect,
      destructive: true,
    );
    if (!ok || !mounted) return;
    _session.disconnect();
    Navigator.of(context).pop();
  }

  // MARK: - 用户操作

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (isTerminalSearchShortcut(event)) {
      _search.open();
      return KeyEventResult.handled;
    }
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
    final selection = _controller.selection;
    if (selection == null) return;
    final text = _session.terminal.buffer.getText(selection);
    _controller.clearSelection();
    if (text.trim().isNotEmpty) await Dialogs.copy(text);
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;
    if (text == null || text.isEmpty || !mounted) return;
    final lines = text.trimRight().split(RegExp(r'\r\n|\r|\n')).length;
    if (lines > 1 && _session.phase == SshShellPhase.connected) {
      final l10n = context.l10n;
      final ok = await Dialogs.confirm(
        title: l10n.terminalPasteTitle,
        message: l10n.terminalPasteMessage(lines),
        confirmText: l10n.paste,
      );
      if (!ok || !mounted) return;
    }
    _controller.clearSelection();
    _session.paste(text);
  }

  void _selectAll() {
    final terminal = _session.terminal;
    final buffer = terminal.buffer;
    if (buffer.height == 0) return;
    _controller.setSelection(
      buffer.createAnchor(0, 0),
      buffer.createAnchor(terminal.viewWidth, buffer.height - 1),
      mode: SelectionMode.line,
    );
  }

  void _openKeys() => unawaited(pushPage<void>(context, const SshKeysPage()));

  List<PopupMenuItem> _recentMenu() {
    final l10n = context.l10n;
    final recent = _session.recentCommands;
    if (recent.isEmpty) return [PopupMenuItem(label: l10n.sshNoRecent)];
    final idle = _session.phase == SshShellPhase.local;
    return [
      for (final command in recent)
        PopupMenuItem(label: command.substring(4), onPressed: idle ? () => _session.runLine(command) : null),
    ];
  }

  List<PopupMenuItem> _fontMenu() => terminalFontMenu(context.l10n, _fontSize, _setFontSize);

  // 连上服务器后自动识别它的 tmux，用标签栏和面板操作（features/tmux）；
  // 服务器不让再开通道时退回按键菜单。

  Future<void> _openTmuxPanel() async {
    final typing = _focusNode.hasFocus;
    await pushPage<void>(
      context,
      TmuxPanelPage(controller: _tmux, prefixByte: _session.tmuxPrefixByte, onPrefix: _setTmuxPrefix),
    );
    // 回到终端后接着打字
    if (mounted && typing) _viewKey.currentState?.requestKeyboard();
  }

  List<PopupMenuItem> _tmuxMenu() {
    final l10n = context.l10n;
    if (_session.phase != SshShellPhase.connected) return [PopupMenuItem(label: l10n.sshTmuxNeedsConnection)];
    return tmuxMenuItems(
      l10n: l10n,
      input: _session,
      onStart: () => unawaited(_startTmux()),
      requestKeyboard: () => _viewKey.currentState?.requestKeyboard(),
      onPrefix: _setTmuxPrefix,
      notice: _session.tmuxLink == TmuxLink.unsupported ? l10n.tmuxLegacySsh : null,
    );
  }

  Future<void> _startTmux() async {
    final name = await askTmuxSessionName(context.l10n);
    if (name == null || !mounted || _session.phase != SshShellPhase.connected) return;
    _session.runSnippet('tmux new-session -A -s $name');
  }

  void _setTmuxPrefix(int byte) {
    if (_session.tmuxPrefixByte == byte) return;
    setState(() => _session.tmuxPrefixByte = byte);
    unawaited(TmuxPrefix.save(ref.read(prefsProvider), byte));
  }

  // MARK: - 界面

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final settings = ref.watch(settingsProvider);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Theme(
        data: terminalDarkTheme(settings),
        child: ListenableBuilder(
          listenable: _session,
          child: _buildBody(),
          builder: (context, body) {
            final busy = _session.phase != SshShellPhase.local;
            return PopScope(
              canPop: !busy,
              onPopInvokedWithResult: (didPop, _) {
                if (!didPop) unawaited(_confirmLeave());
              },
              child: Scaffold(
                title: l10n.sshTitle,
                backgroundColor: TerminalColors.background,
                header: _SshStatusStrip(session: _session),
                iconActions: [
                  IconButtonData(
                    glyph: AppGlyphs.clock,
                    tooltip: l10n.sshRecent,
                    onPressed: null,
                    menuItems: _recentMenu,
                  ),
                  IconButtonData(
                    glyph: AppGlyphs.textSize,
                    tooltip: l10n.terminalFontSize,
                    onPressed: null,
                    menuItems: _fontMenu,
                  ),
                  if (_session.tmuxLink == TmuxLink.ready)
                    IconButtonData(glyph: AppGlyphs.layers, tooltip: l10n.tmuxMenu, onPressed: _openTmuxPanel)
                  else
                    IconButtonData(
                      glyph: AppGlyphs.layers,
                      tooltip: l10n.tmuxMenu,
                      onPressed: null,
                      menuItems: _tmuxMenu,
                    ),
                ],
                menuItems: [
                  PopupMenuItem(label: l10n.paste, glyph: AppGlyphs.paste, onPressed: _paste),
                  PopupMenuItem(label: l10n.selectAll, glyph: AppGlyphs.selectAll, onPressed: _selectAll),
                  PopupMenuItem(label: l10n.terminalSearch, glyph: AppGlyphs.search, onPressed: _search.open),
                  PopupMenuItem(
                    label: l10n.terminalExport,
                    glyph: AppGlyphs.export,
                    onPressed: () =>
                        exportTerminalText(context, _session.terminal, name: _session.target?.display ?? 'local'),
                  ),
                  PopupMenuItem(label: l10n.sshKeysTitle, glyph: AppGlyphs.key, onPressed: _openKeys),
                  PopupMenuItem(
                    label: l10n.sshDisconnect,
                    glyph: AppGlyphs.power,
                    danger: true,
                    section: const PopupMenuSection(),
                    onPressed: busy ? _session.disconnect : null,
                  ),
                ],
                body: body!,
              ),
            );
          },
        ),
      ),
    );
  }

  void _closeSearch() {
    _search.close();
    _focusNode.requestFocus();
  }

  Widget _buildBody() {
    final l10n = context.l10n;
    return Column(
      children: [
        ListenableBuilder(
          listenable: _search,
          builder: (context, _) =>
              _search.isOpen ? TerminalSearchBar(search: _search, onClose: _closeSearch) : const SizedBox.shrink(),
        ),
        Expanded(
          child: SafeArea(
            top: false,
            bottom: false,
            child: Stack(
              children: [
                Positioned.fill(
                  child: MediaQuery.removePadding(
                    context: context,
                    removeTop: true,
                    removeBottom: true,
                    removeLeft: true,
                    removeRight: true,
                    child: TerminalPinchZoom(
                      fontSize: _fontSize,
                      onChanged: _setFontSize,
                      child: TerminalView(
                        _session.terminal,
                        key: _viewKey,
                        scrollController: _scroll,
                        resizeDebounce: const Duration(milliseconds: 150),
                        controller: _controller,
                        focusNode: _focusNode,
                        theme: TerminalColors.xtermTheme,
                        textStyle: TerminalStyle(fontSize: _fontSize),
                        textScaler: TextScaler.noScaling,
                        padding: const EdgeInsets.fromLTRB(4, 2, 2, 0),
                        keyboardAppearance: Brightness.dark,
                        deleteDetection: true,
                        shortcuts: terminalShortcuts,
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
                        : TerminalSelectionBar(
                            copyLabel: l10n.copy,
                            pasteLabel: l10n.paste,
                            closeLabel: l10n.close,
                            onCopy: _copySelection,
                            onPaste: _paste,
                            onClear: _controller.clearSelection,
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
        TmuxStrip(controller: _tmux, onOpenPanel: _openTmuxPanel),
        TerminalKeyBar(session: _session, onToggleKeyboard: _toggleKeyboard),
      ],
    );
  }
}

/// 顶部状态条：本地 / 连接中 / 已连接的服务器，以及远端设置的窗口标题
class _SshStatusStrip extends StatelessWidget {
  const _SshStatusStrip({required this.session});

  final SshShellSession session;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final target = session.target?.display ?? '';
    final (label, color) = switch (session.phase) {
      SshShellPhase.local => (l10n.sshStatusLocal, const Color(0xFF8E8E93)),
      SshShellPhase.connecting => (l10n.sshStatusConnecting(target), const Color(0xFFFF9F0A)),
      SshShellPhase.connected => (target, const Color(0xFF30D158)),
    };
    final style = TerminalColors.mono(12, color: TerminalColors.secondary);
    final title = session.title;
    return Container(
      width: double.infinity,
      color: TerminalColors.chrome,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      child: SafeArea(
        top: false,
        bottom: false,
        child: Row(
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                style: style.copyWith(color: TerminalColors.foreground),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (title != null) ...[
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: style,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                ),
              ),
            ] else
              const Spacer(),
          ],
        ),
      ),
    );
  }
}
