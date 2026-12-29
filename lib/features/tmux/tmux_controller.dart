import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'tmux_host.dart';
import 'tmux_model.dart';

enum TmuxFailure {
  /// 终端前台不是 Shell，没法往里输入 tmux 命令；detail 是前台进程名
  notAtShell,

  /// 连接断了或查询通道不可用
  unavailable,

  /// tmux 报错；detail 是它的错误信息
  command,
}

class TmuxActionException implements Exception {
  const TmuxActionException(this.kind, [this.detail = '']);

  final TmuxFailure kind;
  final String detail;

  @override
  String toString() => detail.isEmpty ? kind.name : detail;
}

/// 自动识别服务器上的 tmux 并操作它：定时带外查询会话 / 窗口 / 窗格，操作也带外执行（按 id 指定目标），
/// 不依赖前缀键，也不受终端里正在运行什么影响。只有“接入会话”要往终端里输入命令，因为 tmux 客户端得跑在这个终端里。
class TmuxController extends ChangeNotifier {
  TmuxController(this.host) {
    host.addListener(_hostChanged);
    _hostChanged();
  }

  final TmuxHost host;

  TmuxLink _link = TmuxLink.offline;
  Object? _context;
  TmuxSnapshot? _snapshot;
  Object? _error;
  String? _signature;
  bool _refreshing = false;
  bool _refreshAgain = false;
  bool _active = true;
  bool _disposed = false;
  bool _stripHidden = false;
  int _failures = 0;
  DateTime _lastRefresh = DateTime.fromMillisecondsSinceEpoch(0);
  bool? _lastAltBuffer;
  Timer? _ticker;
  final List<Timer> _pending = [];

  TmuxLink get link => _link;

  /// 最近一次查询到的状态；还没查到（或连接断开）时为 null
  TmuxSnapshot? get snapshot => _snapshot;

  /// 最近一次查询的错误（查询成功后清空）
  Object? get error => _error;

  bool get loading => _link == TmuxLink.ready && _snapshot == null && _error == null;

  /// 用户收起了“发现会话”的提示条（换一条连接后重新出现）
  bool get stripHidden => _stripHidden;

  /// 页面在前台时才轮询
  set active(bool value) {
    if (_active == value) return;
    _active = value;
    _syncTicker();
    if (value && _link == TmuxLink.ready) unawaited(refresh());
  }

  void hideStrip() {
    if (_stripHidden) return;
    _stripHidden = true;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    host.removeListener(_hostChanged);
    _ticker?.cancel();
    for (final timer in _pending) {
      timer.cancel();
    }
    super.dispose();
  }

  // MARK: - 查询

  void _hostChanged() {
    if (_disposed) return;
    final link = host.tmuxLink;
    final context = host.tmuxContext;
    if (link != _link) {
      _link = link;
      _context = context;
      if (link == TmuxLink.ready) {
        _stripHidden = false;
        _failures = 0;
        _syncTicker();
        unawaited(refresh());
      } else {
        _syncTicker();
        _snapshot = null;
        _error = null;
        _signature = null;
        notifyListeners();
      }
      return;
    }
    if (link == TmuxLink.ready && context != _context) {
      // 前台进程变了（进入或离开 tmux、打开了别的程序）
      _context = context;
      _refreshLater(const [Duration(milliseconds: 150)]);
    }
  }

  void _syncTicker() {
    final wanted = _active && _link == TmuxLink.ready && !_disposed;
    if (wanted && _ticker == null) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    } else if (!wanted) {
      _ticker?.cancel();
      _ticker = null;
    }
  }

  Duration get _interval {
    // 连续失败时放慢，免得对着一台有问题的服务器不停地查
    if (_failures > 0) return Duration(seconds: math.min(3 * (1 << math.min(_failures - 1, 5)), 60));
    final snapshot = _snapshot;
    if (snapshot == null) return const Duration(seconds: 3);
    if (snapshot.state == TmuxServerState.notInstalled) return const Duration(seconds: 60);
    return snapshot.attached ? const Duration(seconds: 4) : const Duration(seconds: 12);
  }

  void _tick() {
    if (_disposed || !_active || _link != TmuxLink.ready) return;
    // 进入 / 离开全屏程序多半是接入或分离了 tmux：SSH 上没有前台进程的推送，靠这个及时发现
    final alt = host.terminal.isUsingAltBuffer;
    final flipped = _lastAltBuffer != null && alt != _lastAltBuffer;
    _lastAltBuffer = alt;
    if (flipped || DateTime.now().difference(_lastRefresh) >= _interval) unawaited(refresh());
  }

  void _refreshLater(List<Duration> delays) {
    for (final delay in delays) {
      late final Timer timer;
      timer = Timer(delay, () {
        _pending.remove(timer);
        unawaited(refresh());
      });
      _pending.add(timer);
    }
  }

  /// 重新查询。正在查询时排队再查一次，保证拿到的是调用之后的状态。
  Future<void> refresh() async {
    if (_disposed || _link != TmuxLink.ready) return;
    if (_refreshing) {
      _refreshAgain = true;
      return;
    }
    _refreshing = true;
    try {
      do {
        _refreshAgain = false;
        await _load();
      } while (_refreshAgain && !_disposed && _link == TmuxLink.ready);
    } finally {
      _refreshing = false;
    }
  }

  Future<void> _load() async {
    _lastRefresh = DateTime.now();
    try {
      final result = await host.runTmux(TmuxSnapshot.queryArgs);
      if (_disposed || _link != TmuxLink.ready) return;
      final alt = host.terminal.isUsingAltBuffer;
      _failures = 0;
      final signature = [
        result.code,
        result.tty,
        result.foreground,
        result.foregroundPid,
        alt,
        result.out,
        result.err,
      ].join('\n');
      if (signature == _signature && _error == null) return;
      final snapshot = TmuxSnapshot.parse(result, altBuffer: alt);
      _signature = signature;
      _snapshot = snapshot;
      _error = null;
      notifyListeners();
    } catch (e) {
      if (_disposed) return;
      _failures++;
      // 连接断开时由 link 的变化收场，这里不用报错
      if (e is TmuxUnavailableException || _link != TmuxLink.ready) return;
      if ('$_error' != '$e') {
        _error = e;
        notifyListeners();
      }
    }
  }

  // MARK: - 操作

  Future<TmuxResult> _exec(List<String> args) async {
    final TmuxResult result;
    try {
      result = await host.runTmux(args);
    } on TmuxUnavailableException {
      throw const TmuxActionException(TmuxFailure.unavailable);
    } on TimeoutException {
      throw const TmuxActionException(TmuxFailure.unavailable);
    }
    if (!result.ok) {
      throw TmuxActionException(
        TmuxFailure.command,
        result.err.isEmpty ? 'tmux exited with ${result.code}' : result.err,
      );
    }
    return result;
  }

  Future<void> _run(List<String> args) async {
    try {
      await _exec(args);
    } finally {
      _refreshLater(const [Duration(milliseconds: 80), Duration(milliseconds: 900)]);
    }
  }

  /// 往终端里输入命令前确认前台是 Shell：否则这行字会进到 vim、Codex 之类的程序里
  void _requireShell() {
    final snapshot = _snapshot;
    final alt = host.terminal.isUsingAltBuffer;
    final atShell = snapshot == null ? !alt : snapshot.atShell(altBuffer: alt);
    if (!atShell) throw TmuxActionException(TmuxFailure.notAtShell, snapshot?.foreground ?? '');
  }

  void _type(String command) {
    host.runSnippet(command);
    // 接入要等 tmux 画完屏幕
    _refreshLater(const [Duration(milliseconds: 600), Duration(milliseconds: 1800)]);
  }

  static final _plainName = RegExp(r'^[A-Za-z0-9_][A-Za-z0-9_+-]*$');

  /// 输入到 Shell 里的会话目标：简单的名字直接用，其余用会话 id（`'$3'`），免得处理引号和 tmux 的目标语法
  static String typedTarget(TmuxSession session) =>
      _plainName.hasMatch(session.name) ? session.name : shellQuote(session.id);

  /// 接入会话（终端还不在 tmux 里）或切换到它（已经在 tmux 里）；[window] 同时把它设为当前窗口
  Future<void> openSession(TmuxSession session, {TmuxWindow? window}) async {
    final client = _snapshot?.client;
    if (client != null) {
      await _run([
        if (window != null) ...['select-window', '-t', window.id, ';'],
        'switch-client', '-c', client.tty, '-t', session.id, //
      ]);
      return;
    }
    _requireShell();
    if (window != null && !window.active) await _exec(['select-window', '-t', window.id]);
    _type('tmux attach -t ${typedTarget(session)}');
  }

  /// 新建会话并进入；已有同名会话时直接进入
  Future<void> newSession(String name) async {
    final snapshot = _snapshot;
    final existing = snapshot?.sessions.where((s) => s.name == name).firstOrNull;
    if (existing != null) return openSession(existing);
    final client = snapshot?.client;
    if (client == null) {
      _requireShell();
      _type('tmux new-session -A -s ${_plainName.hasMatch(name) ? name : shellQuote(name)}');
      return;
    }
    final created = await _exec(['new-session', '-d', '-P', '-F', '#{session_id}', '-s', name]);
    final id = created.out.trim();
    await _run(['switch-client', '-c', client.tty, '-t', id.startsWith(r'$') ? id : name]);
  }

  Future<void> renameSession(TmuxSession session, String name) => _run(['rename-session', '-t', session.id, name]);

  Future<void> killSession(TmuxSession session) => _run(['kill-session', '-t', session.id]);

  /// 在会话里新建窗口（目录跟随该会话当前窗格）；不是当前会话时顺便进入它
  Future<void> newWindow(TmuxSession session) async {
    final current = _snapshot?.current;
    final elsewhere = current?.id != session.id;
    if (elsewhere && _snapshot?.client == null) _requireShell();
    await _run(['new-window', '-t', '${session.id}:', '-c', '#{pane_current_path}']);
    if (elsewhere) await openSession(session);
  }

  Future<void> selectWindow(TmuxSession session, TmuxWindow window) => openSession(session, window: window);

  Future<void> renameWindow(TmuxWindow window, String name) => _run(['rename-window', '-t', window.id, name]);

  Future<void> killWindow(TmuxWindow window) => _run(['kill-window', '-t', window.id]);

  Future<void> selectPane(TmuxPane pane) => _run(['select-pane', '-t', pane.id]);

  /// 把窗格一分为二：[sideBySide] 左右分，否则上下分
  Future<void> splitPane(TmuxPane pane, {required bool sideBySide}) =>
      _run(['split-window', sideBySide ? '-h' : '-v', '-t', pane.id, '-c', '#{pane_current_path}']);

  /// 放大到整个窗口 / 还原
  Future<void> zoomPane(TmuxPane pane) => _run(['resize-pane', '-Z', '-t', pane.id]);

  Future<void> killPane(TmuxPane pane) => _run(['kill-pane', '-t', pane.id]);

  /// 进入滚动查看（复制模式）；已经在里面时退出
  Future<void> toggleScroll(TmuxPane pane) async {
    if (!pane.inMode) return _run(['copy-mode', '-t', pane.id]);
    try {
      await _run(['send-keys', '-t', pane.id, '-X', 'cancel']);
    } on TmuxActionException catch (e) {
      // tmux 2.4 之前没有 -X
      if (e.kind != TmuxFailure.command) rethrow;
      await _run(['send-keys', '-t', pane.id, 'q']);
    }
  }

  /// 换一种窗格排布
  Future<void> nextLayout(TmuxWindow window) => _run(['next-layout', '-t', window.id]);

  /// 触摸操作：点按切换窗格和窗口，滑动滚动内容
  Future<void> setMouse(bool on) => _run(['set-option', '-g', 'mouse', on ? 'on' : 'off']);

  /// 分离：回到 Shell，会话在后台继续运行
  Future<void> detach() async {
    final client = _snapshot?.client;
    if (client == null) return;
    await _run(['detach-client', '-t', client.tty]);
  }
}
