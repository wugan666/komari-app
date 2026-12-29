import 'dart:async';
import 'dart:convert';
import 'dart:io' show HandshakeException, HttpException, SocketException, WebSocketException, WebSocketStatus;
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:xterm/xterm.dart';

import '../../api/komari_client.dart';
import '../../l10n/l10n.dart';
import '../../models/instance.dart';
import '../../models/node.dart';
import '../../util/json.dart';
import '../tmux/tmux_host.dart';
import '../tmux/tmux_model.dart';
import 'terminal_input.dart';

export 'terminal_input.dart';

// 终端 WebSocket 协议与网页端一致（移植自 Komari/Features/Terminal/TerminalSession.swift；
// 网页端 komari-web/src/pages/terminal/TerminalSession.tsx，服务端 komari/web/api/terminal/control.go）：
//   - GET /api/admin/client/:uuid/terminal 升级为 WebSocket
//   - 新建会话：shell_integration=1、keepalive_seconds、client_id，需要时带 2fa_code
//   - 重新附着：request_id + client_id（不需要两步验证）
//   - 二进制帧 = 终端输入输出；文本帧 = JSON 控制消息 {type: ...}
//       服务端 → 客户端：assigned{request_id} / ready / heartbeat{id} / abort / meta{meta} / terminate
//       客户端 → 服务端：resize{cols, rows} / heartbeat{id} / terminate
//   - 自有被控端（meta 里带 tmux_rpc）另外接受 tmux{id, args}：带外执行 tmux 命令，
//     结果放在 meta.tmux{id, code, out, err} 里带回（见 komari-agent terminal/tmux.go）。
//   - 非 JSON 或没有 type 的文本帧按终端输出处理，不认识的 type 忽略。

/// 终端连接阶段
enum TerminalPhaseKind {
  idle,
  connecting,

  /// WebSocket 已建立（收到 assigned），等待被控端附着（ready）
  waitingAgent,
  connected,

  /// 意外断开后自动重连中（第 attempt 次）
  reconnecting,

  /// 已断开，但主控仍保留会话，可以用 request_id 重新附着
  disconnected,

  /// 会话已终止（terminate），重新连接会新建会话
  ended,
  failed,
}

@immutable
class TerminalPhase {
  const TerminalPhase._(this.kind, {this.attempt = 0, this.message = ''});

  static const idle = TerminalPhase._(TerminalPhaseKind.idle);
  static const connecting = TerminalPhase._(TerminalPhaseKind.connecting);
  static const waitingAgent = TerminalPhase._(TerminalPhaseKind.waitingAgent);
  static const connected = TerminalPhase._(TerminalPhaseKind.connected);

  const TerminalPhase.reconnecting(int attempt) : this._(TerminalPhaseKind.reconnecting, attempt: attempt);
  const TerminalPhase.disconnected(String message) : this._(TerminalPhaseKind.disconnected, message: message);
  const TerminalPhase.ended(String message) : this._(TerminalPhaseKind.ended, message: message);
  const TerminalPhase.failed(String message) : this._(TerminalPhaseKind.failed, message: message);

  final TerminalPhaseKind kind;
  final int attempt;
  final String message;

  bool get isBusy => switch (kind) {
    TerminalPhaseKind.idle ||
    TerminalPhaseKind.connecting ||
    TerminalPhaseKind.waitingAgent ||
    TerminalPhaseKind.reconnecting => true,
    _ => false,
  };

  @override
  bool operator ==(Object other) =>
      other is TerminalPhase && other.kind == kind && other.attempt == attempt && other.message == message;

  @override
  int get hashCode => Object.hash(kind, attempt, message);
}

/// admin:listRecoverableTerminalSessions 的结果项（komari/web/api/terminal/recoverable.go RecoverableSession）
class TerminalRecoverableSession {
  const TerminalRecoverableSession({required this.requestId, required this.uuid, this.agentConnected});

  factory TerminalRecoverableSession.fromJson(Map<String, dynamic> json) => TerminalRecoverableSession(
    requestId: asString(json['request_id']) ?? '',
    uuid: asString(json['uuid']) ?? '',
    agentConnected: asBool(json['agent_connected']),
  );

  final String requestId;
  final String uuid;
  final bool? agentConnected;
}

/// 发现可恢复会话时用户的选择
enum TerminalRecoverChoice { resume, terminateAndStartNew, startNew }

/// 一个节点的网页终端会话：WebSocket 连接、控制消息、重连、会话恢复与两步验证。
/// 自己持有 xterm 的 [Terminal]，页面只负责显示与把用户操作转进来。
class TerminalSession extends ChangeNotifier with TerminalInput implements TmuxHost {
  TerminalSession({required this.client, required this.node}) {
    terminal = Terminal(
      maxLines: 5000,
      onOutput: handleTerminalOutput,
      onResize: (cols, rows, _, _) => updateSize(cols, rows),
      onTitleChange: updateTitle,
      onPrivateOSC: _onPrivateOsc,
    );
  }

  static const keepaliveSeconds = 1800;
  static const heartbeatInterval = Duration(seconds: 10);
  static const pingInterval = Duration(seconds: 10);
  static const maxAutoRetries = 5;

  /// 凭据刷新（重新登录）后由页面替换
  KomariClient client;
  final Node node;
  @override
  late final Terminal terminal;

  /// 由页面在 didChangeDependencies 里设置
  late AppLocalizations l10n;

  /// 需要两步验证码时询问用户；返回 null 表示取消
  Future<String?> Function(String? hint)? onTwoFactorRequired;

  /// 发现可恢复会话时询问用户；返回 null 按“新建会话”处理
  Future<TerminalRecoverChoice?> Function(String message)? onRecoverableFound;

  /// 第一次连上时弹出键盘
  VoidCallback? onFocusKeyboard;

  /// 握手返回 401（登录失效）
  VoidCallback? onUnauthorized;

  TerminalPhase _phase = TerminalPhase.idle;
  String? _requestId;
  int? _latencyMs;
  String _title = '';
  String? _workingDirectory;
  String? _foregroundProcess;
  int? _foregroundPid;
  String? _tty;
  bool _metaSeen = false;
  bool _tmuxRpc = false;
  int _tmuxSeq = 0;
  final Map<String, Completer<TmuxResult>> _tmuxPending = {};
  List<TerminalRecoverableSession> _recoverable = const [];

  final String _clientId = _randomUuid();

  WebSocketChannel? _socket;
  StreamSubscription<dynamic>? _subscription;
  bool _socketAssigned = false;
  bool _agentReady = false;
  bool _receivedOutput = false;
  bool _terminated = false;
  bool _isActive = false;
  bool _disposed = false;
  int _generation = 0;
  Timer? _heartbeatTimer;
  Timer? _retryTimer;
  Timer? _nudgeTimer;
  int _retryAttempt = 0;
  String? _pendingOtp;
  bool? _twoFactorEnabled;
  String? _twoFactorHint;
  int _cols = 80;
  int _rows = 24;
  (int, int)? _lastSentSize;
  int _heartbeatSeq = 0;
  final Map<String, int> _pendingHeartbeats = {};
  final Stopwatch _clock = Stopwatch()..start();
  bool _hasWrittenOutput = false;
  bool _didAutoFocus = false;
  late ByteConversionSink _decoder = _newDecoder();

  TerminalPhase get phase => _phase;
  String? get requestId => _requestId;
  int? get latencyMs => _latencyMs;
  String get title => _title;

  /// 有可以结束的会话（已分配 request_id 或连接仍在）
  bool get hasSession => _requestId != null || _socket != null;

  /// 状态栏显示的附加信息：工作目录 / 前台进程 / 终端标题
  String? get detailText {
    final cwd = _workingDirectory;
    if (cwd != null && cwd.isNotEmpty) return cwd;
    final process = _foregroundProcess;
    if (process != null && process.isNotEmpty) return process;
    return _title.isEmpty ? null : _title;
  }

  TerminalRecoverableSession? get _preferredRecoverable {
    if (_recoverable.isEmpty) return null;
    return _recoverable.lastWhere((s) => s.agentConnected == true, orElse: () => _recoverable.last);
  }

  String get _recoverableMessage {
    final count = _recoverable.length;
    final online = _preferredRecoverable?.agentConnected == true;
    if (count > 1) {
      return online ? l10n.terminalRecoverableManyOnline(count) : l10n.terminalRecoverableManyOffline(count);
    }
    return online ? l10n.terminalRecoverableOneOnline : l10n.terminalRecoverableOneOffline;
  }

  // MARK: - 生命周期

  /// 页面出现：首次进入时检查可恢复会话再连接；断开状态下重新附着。
  void activate() {
    if (_disposed) return;
    _isActive = true;
    switch (_phase.kind) {
      case TerminalPhaseKind.idle:
        unawaited(_begin());
      case TerminalPhaseKind.disconnected:
        if (_requestId != null) reconnect();
      default:
        break;
    }
  }

  /// 断开但保留会话：只关闭 WebSocket，不发送 terminate，主控会保留会话以便恢复。
  void suspend() {
    _isActive = false;
    _cancelRetry();
    _closeSocket();
    if (!_terminated) {
      if (_requestId != null) {
        _setPhase(TerminalPhase.disconnected(l10n.terminalKeptOnServer));
      } else if (_phase.kind == TerminalPhaseKind.connecting) {
        _setPhase(TerminalPhase.idle);
      }
    }
    _changed();
  }

  DateTime? _pausedAt;

  /// App 进入后台：记下时间，回来时判断连接是否可能已经失效。
  void appPaused() => _pausedAt ??= DateTime.now();

  /// App 回到前台：连接已断开时立即重新附着（重连等待中的也不再等）；
  /// 离开较久时连接可能已在不知情中失效（iOS 挂起了 App、主控放弃了它），先探测一下。
  void appResumed() {
    final pausedAt = _pausedAt;
    _pausedAt = null;
    if (_disposed || !_isActive || _requestId == null || _terminated) return;
    switch (_phase.kind) {
      case TerminalPhaseKind.disconnected:
      case TerminalPhaseKind.reconnecting:
        reconnect();
      case TerminalPhaseKind.connected when pausedAt != null && DateTime.now().difference(pausedAt) >= probeAfter:
        _probe();
      default:
        break;
    }
  }

  /// 离开多久后回来要探测连接
  static const probeAfter = Duration(seconds: 15);

  /// 发一次心跳，几秒内没有回音就当连接已失效，重新附着原会话。
  void _probe() {
    final before = _heartbeatSeq;
    _sendHeartbeat();
    if (_heartbeatSeq == before) return;
    final id = '$_heartbeatSeq';
    final current = _generation;
    Timer(const Duration(seconds: 4), () {
      if (_disposed || !_isActive || current != _generation) return;
      if (_pendingHeartbeats.containsKey(id)) reconnect();
    });
  }

  /// 页面关闭：[terminate] 为 true 时正常结束会话（terminate 控制帧或 RPC 兜底），否则只断开连接。
  void close({required bool terminate}) {
    if (_disposed) return;
    if (terminate && !_terminated) {
      _endSession(quiet: true);
    } else {
      _isActive = false;
      _cancelRetry();
      _closeSocket();
    }
    _disposed = true;
    _isActive = false;
    _cancelRetry();
    _nudgeTimer?.cancel();
    _stopHeartbeat();
    dispose();
  }

  Future<void> _begin() async {
    if (!client.isAdmin) {
      _setPhase(TerminalPhase.failed(l10n.terminalAdminRequired));
      return;
    }
    _setPhase(TerminalPhase.connecting);
    final token = _generation;
    final recoverable = await _loadRecoverable();
    if (_disposed || !_isActive || token != _generation || _phase.kind != TerminalPhaseKind.connecting) return;
    if (recoverable.isEmpty) {
      _connect();
      return;
    }
    _recoverable = recoverable;
    final choice = await onRecoverableFound?.call(_recoverableMessage);
    if (_disposed || !_isActive || token != _generation) return;
    switch (choice) {
      case TerminalRecoverChoice.resume:
        resumeRecoverable();
      case TerminalRecoverChoice.terminateAndStartNew:
        unawaited(terminateRecoverableAndStartNew());
      case TerminalRecoverChoice.startNew:
      case null:
        startNewSession();
    }
  }

  Future<List<TerminalRecoverableSession>> _loadRecoverable() async {
    try {
      final result = await client.call('admin:listRecoverableTerminalSessions', {'uuid': node.uuid});
      return asList(result)
          .map((e) => TerminalRecoverableSession.fromJson(asMap(e)))
          .where((s) => s.uuid == node.uuid && s.requestId.isNotEmpty)
          .toList();
    } catch (_) {
      // 旧版主控没有该方法或权限不足时直接新建会话
      return const [];
    }
  }

  // MARK: - 用户操作

  void resumeRecoverable() {
    final target = _preferredRecoverable;
    if (target == null) {
      startNewSession();
      return;
    }
    _recoverable = const [];
    _requestId = target.requestId;
    _connect(reattach: target.requestId);
  }

  void startNewSession() {
    _recoverable = const [];
    _requestId = null;
    _connect();
  }

  Future<void> terminateRecoverableAndStartNew() async {
    final ids = _recoverable.map((s) => s.requestId).toList();
    _recoverable = const [];
    _setPhase(TerminalPhase.connecting);
    try {
      await client.call('admin:terminateTerminalSessions', {'request_ids': ids});
    } catch (_) {}
    if (_disposed || !_isActive || _phase.kind != TerminalPhaseKind.connecting) return;
    startNewSession();
  }

  /// 重新连接：有 request_id 时重新附着原会话，会话已结束时新建会话。
  void reconnect() {
    if (_disposed) return;
    _isActive = true;
    _cancelRetry();
    _retryAttempt = 0;
    if (_phase.kind == TerminalPhaseKind.ended) {
      _requestId = null;
      _clearTerminal();
    }
    _connect(reattach: _requestId);
  }

  /// 用户主动结束会话：发送 terminate 控制帧并关闭连接（不可恢复）。
  void endSession() => _endSession(quiet: false);

  void _endSession({required bool quiet}) {
    _cancelRetry();
    final id = _requestId;
    final socket = _socket;
    if (socket != null && _socketAssigned) {
      _generation++;
      final subscription = _subscription;
      _subscription = null;
      if (subscription != null) unawaited(subscription.cancel());
      _stopHeartbeat();
      _socket = null;
      _socketAssigned = false;
      socket.sink.add(jsonEncode({'type': 'terminate'}));
      _closeSink(socket, WebSocketStatus.normalClosure);
      _failTmuxPending();
    } else {
      _closeSocket();
      if (id != null) {
        // 连接不在时用 RPC 兜底结束（与网页端关闭标签时的处理一致）
        unawaited(
          client
              .call('admin:terminateTerminalSessions', {'request_id': id, 'client_id': _clientId})
              .then((_) {}, onError: (_) {}),
        );
      }
    }
    _terminated = true;
    _requestId = null;
    _latencyMs = null;
    _pendingHeartbeats.clear();
    if (quiet) return;
    _writeNotice(l10n.terminalSessionEnded);
    _setPhase(TerminalPhase.ended(l10n.terminalSessionEnded));
  }

  void submitTwoFactorCode(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length != 6) {
      _twoFactorHint = l10n.terminalTwoFactorFormat;
      _presentTwoFactorPrompt();
      return;
    }
    _twoFactorHint = null;
    _pendingOtp = digits;
    _requestId = null;
    _connect();
  }

  void cancelTwoFactor() {
    _pendingOtp = null;
    _setPhase(TerminalPhase.failed(l10n.terminalTwoFactorNeeded));
  }

  /// 主控上报的前台进程名（仅部分主控提供，原版为 null）
  String? get foregroundProcess => _foregroundProcess;

  /// 前台是 Shell，或主控没有上报（无从判断）
  bool get atShell {
    final process = _foregroundProcess;
    if (process == null) return true;
    final name = process.split('/').last.replaceFirst(RegExp(r'^-'), '');
    return const {'bash', 'zsh', 'sh', 'fish', 'dash', 'ash', 'ksh', 'tcsh', 'csh', 'busybox'}.contains(name);
  }

  // MARK: - tmux
  //
  // 被控端在终端会话的控制通道里代为执行 tmux 命令：不占用屏幕，不依赖前缀键，也不需要另外的权限。

  @override
  TmuxLink get tmuxLink {
    if (_phase.kind != TerminalPhaseKind.connected || !_socketAssigned || !_metaSeen) return TmuxLink.offline;
    return _tmuxRpc ? TmuxLink.ready : TmuxLink.unsupported;
  }

  @override
  Object? get tmuxContext => (_tty, _foregroundProcess, _foregroundPid);

  @override
  Future<TmuxResult> runTmux(List<String> args) {
    if (tmuxLink != TmuxLink.ready) return Future.error(const TmuxUnavailableException());
    final id = 't${++_tmuxSeq}';
    final completer = Completer<TmuxResult>();
    _tmuxPending[id] = completer;
    _sendControl({'type': 'tmux', 'id': id, 'args': args});
    return completer.future.timeout(
      tmuxTimeout,
      onTimeout: () {
        _tmuxPending.remove(id);
        throw TimeoutException('tmux');
      },
    );
  }

  /// 被控端自己的超时是 5 秒，这里再留一点往返的余量
  static const tmuxTimeout = Duration(seconds: 9);

  void _completeTmux(Map<String, dynamic> reply) {
    final completer = _tmuxPending.remove(asString(reply['id']));
    if (completer == null || completer.isCompleted) return;
    completer.complete(
      TmuxResult(
        code: asInt(reply['code']) ?? -1,
        out: asString(reply['out']) ?? '',
        err: asString(reply['err']) ?? '',
        tty: _tty,
        foreground: _foregroundProcess,
        foregroundPid: _foregroundPid,
      ),
    );
  }

  void _failTmuxPending() {
    if (_tmuxPending.isEmpty) return;
    final pending = _tmuxPending.values.toList();
    _tmuxPending.clear();
    for (final completer in pending) {
      if (!completer.isCompleted) completer.completeError(const TmuxUnavailableException());
    }
  }

  // MARK: - 尺寸、标题、工作目录

  /// 由 xterm 在布局时回调；这里只发 resize 帧，不通知界面。
  void updateSize(int cols, int rows) {
    if (cols <= 0 || rows <= 0) return;
    _cols = cols;
    _rows = rows;
    _sendResize(force: false);
  }

  void updateTitle(String value) {
    if (_title == value) return;
    _title = value;
    _changed();
  }

  /// OSC 7 上报的工作目录（file://host/path）
  void updateDirectory(String? value) {
    if (value == null || value.isEmpty) return;
    var directory = value;
    if (value.toLowerCase().startsWith('file://')) {
      final uri = Uri.tryParse(value);
      if (uri != null && uri.path.isNotEmpty) {
        try {
          directory = Uri.decodeComponent(uri.path);
        } catch (_) {
          directory = uri.path;
        }
      }
    }
    if (_workingDirectory == directory) return;
    _workingDirectory = directory;
    _changed();
  }

  void _onPrivateOsc(String code, List<String> args) {
    if (handleCommonOsc(code, args)) return;
    if (code == '7') updateDirectory(args.join(';'));
  }

  void _sendResize({required bool force}) {
    if (_socket == null || !_socketAssigned) return;
    final size = (_cols, _rows);
    if (!force && _lastSentSize == size) return;
    _lastSentSize = size;
    _sendControl({'type': 'resize', 'cols': _cols, 'rows': _rows});
  }

  // MARK: - WebSocket

  void _connect({String? reattach}) {
    if (_disposed) return;
    _cancelRetry();
    _closeSocket();
    _terminated = false;
    _agentReady = false;
    _receivedOutput = false;
    // 被控端在每次附着时都会重发 meta，由它重新说明支不支持 tmux 指令
    _metaSeen = false;
    _tmuxRpc = false;
    _decoder = _newDecoder();
    final current = ++_generation;

    final query = <String, String>{};
    if (reattach != null) {
      // 重新附着由主控按会话所有者校验，不需要也不能复用两步验证码
      query['request_id'] = reattach;
    } else {
      final otp = _pendingOtp;
      if (otp != null) query['2fa_code'] = otp;
      query['shell_integration'] = '1';
      query['keepalive_seconds'] = '$keepaliveSeconds';
    }
    query['client_id'] = _clientId;

    final WebSocketChannel socket;
    try {
      socket = client.connectWebSocket(
        '/api/admin/client/${node.uuid}/terminal',
        query: query,
        pingInterval: pingInterval,
      );
    } catch (e) {
      _setPhase(TerminalPhase.failed(_describeError(e)));
      return;
    }
    _socket = socket;
    if (_phase.kind != TerminalPhaseKind.reconnecting) _setPhase(TerminalPhase.connecting);
    // 握手错误同样会出现在 stream 上，这里只是避免未处理的 Future 错误
    unawaited(socket.ready.then((_) {}, onError: (_) {}));
    Object? failure;
    _subscription = socket.stream.listen(
      (message) {
        if (current != _generation) return;
        if (message is String) {
          _handleText(message);
        } else if (message is List<int>) {
          _handleOutputBytes(message);
        }
      },
      onError: (Object error) {
        failure ??= error;
      },
      onDone: () {
        if (current != _generation) return;
        unawaited(_handleFailure(failure, current));
      },
    );
  }

  void _handleText(String text) {
    Object? decoded;
    try {
      decoded = jsonDecode(text);
    } catch (_) {}
    final type = decoded is Map ? decoded['type'] : null;
    if (decoded is! Map || type is! String || type.isEmpty) {
      // 不是控制消息：按终端输出处理（与网页端一致）
      _handleOutputText(text);
      return;
    }
    switch (type) {
      case 'assigned':
        // 会话已建立，记住 request_id，此后任何一侧掉线都能用它重连
        final id = asString(decoded['request_id']);
        if (id != null && id.isNotEmpty) _requestId = id;
        _pendingOtp = null;
        _twoFactorHint = null;
        _markSocketOpen();
      case 'ready':
        // 被控端就位，转发开始
        _markSocketOpen();
        _agentReady = true;
        _retryAttempt = 0;
        _setPhase(TerminalPhase.connected);
        _sendResize(force: true);
        _sendHeartbeat();
        _autoFocusOnce();
      case 'heartbeat':
        final id = asString(decoded['id']);
        final sentAt = id == null ? null : _pendingHeartbeats.remove(id);
        if (sentAt != null) {
          _latencyMs = math.max(1, _clock.elapsedMilliseconds - sentAt);
          _changed();
        }
      case 'abort':
        // 被控端意外掉线：会话仍保留，等待它重新连上后再次 ready
        _agentReady = false;
        _latencyMs = null;
        _pendingHeartbeats.clear();
        _failTmuxPending();
        _setPhase(TerminalPhase.waitingAgent);
      case 'meta':
        final meta = decoded['meta'];
        if (meta is Map) _applyMeta(asMap(meta));
      case 'terminate':
        _handleTerminate();
      default:
        // 未知控制消息：忽略
        break;
    }
  }

  /// 收到 assigned（升级后的第一条消息）即视为连接建立：同步尺寸并开始心跳。
  void _markSocketOpen() {
    if (_socketAssigned) return;
    _socketAssigned = true;
    _lastSentSize = null;
    if (!_agentReady) _setPhase(TerminalPhase.waitingAgent);
    _sendResize(force: true);
    _startHeartbeat();
  }

  void _handleOutputBytes(List<int> bytes) {
    if (bytes.isEmpty) return;
    _noteOutput();
    _decoder.add(bytes);
  }

  void _handleOutputText(String text) {
    if (text.isEmpty) return;
    _noteOutput();
    terminal.write(text);
  }

  void _noteOutput() {
    // 有输出说明被控端已附着
    if (_phase.kind != TerminalPhaseKind.connected) {
      _agentReady = true;
      _retryAttempt = 0;
      _setPhase(TerminalPhase.connected);
      _autoFocusOnce();
    }
    if (!_receivedOutput) {
      _receivedOutput = true;
      _scheduleResizeNudge();
    }
    _hasWrittenOutput = true;
  }

  /// 与网页端一致：首帧输出 200ms 后再强制同步一次尺寸，让远端按实际大小重绘。
  void _scheduleResizeNudge() {
    final current = _generation;
    _nudgeTimer?.cancel();
    _nudgeTimer = Timer(const Duration(milliseconds: 200), () {
      if (_disposed || _generation != current) return;
      _sendResize(force: true);
    });
  }

  void _applyMeta(Map<String, dynamic> meta) {
    var changed = false;
    final cwd = meta['cwd'];
    if (cwd is String && cwd.isNotEmpty && _workingDirectory != cwd) {
      _workingDirectory = cwd;
      changed = true;
    }
    final process = meta['fg_process'];
    if (process is String) {
      final value = process.isEmpty ? null : process;
      if (_foregroundProcess != value) {
        _foregroundProcess = value;
        changed = true;
      }
    }
    final fgPid = asInt(meta['fg_pid']);
    if (fgPid != null && fgPid != _foregroundPid) {
      _foregroundPid = fgPid;
      changed = true;
    }
    final tty = meta['tty'];
    if (tty is String && tty.isNotEmpty && tty != _tty) {
      _tty = tty;
      changed = true;
    }
    final rpc = meta['tmux_rpc'] == true;
    if (rpc != _tmuxRpc || !_metaSeen) {
      _tmuxRpc = rpc;
      _metaSeen = true;
      changed = true;
    }
    if (changed) _changed();
    final reply = meta['tmux'];
    if (reply is Map) _completeTmux(asMap(reply));
  }

  void _handleTerminate() {
    final String message;
    if (!_socketAssigned) {
      message = l10n.terminalSessionExpired;
    } else if (!_agentReady && !_receivedOutput) {
      message = l10n.terminalAgentRejected;
    } else {
      message = l10n.terminalSessionEnded;
    }
    _terminated = true;
    _requestId = null;
    _cancelRetry();
    _closeSocket(code: WebSocketStatus.normalClosure);
    _writeNotice(message);
    _setPhase(TerminalPhase.ended(message));
  }

  Future<void> _handleFailure(Object? error, int current) async {
    final status = _httpStatusOf(error);
    _socket = null;
    _subscription = null;
    _socketAssigned = false;
    _lastSentSize = null;
    _stopHeartbeat();
    _latencyMs = null;
    _pendingHeartbeats.clear();
    _failTmuxPending();
    if (_terminated || _disposed) {
      _changed();
      return;
    }

    switch (status) {
      case 400:
        _setPhase(TerminalPhase.failed(l10n.terminalNodeNotFound));
        return;
      case 403:
        _setPhase(TerminalPhase.failed(l10n.terminalForbidden));
        return;
      case 429:
        _pendingOtp = null;
        _setPhase(TerminalPhase.failed(l10n.terminalTooManyTwoFactor));
        return;
    }

    if (_requestId == null) {
      await _handleHandshakeRejection(status, error, current);
      return;
    }
    if (status == 401) {
      _failUnauthorized();
      return;
    }
    // 主控仍保留会话：自动用 request_id 重新附着
    _scheduleAutoReconnect(_describeError(error));
  }

  /// 新建会话在握手阶段被拒绝。主控对需要两步验证的新会话直接返回 401（AuthSensitive.go），
  /// 网页端据 /api/me 的 2fa_enabled 判断后提示输入验证码，这里用 common:getMe 的同名字段。
  Future<void> _handleHandshakeRejection(int? status, Object? error, int current) async {
    final usedCode = _pendingOtp != null;
    _pendingOtp = null;
    final inner = error is WebSocketChannelException ? error.inner : error;
    final badResponse = status == null && inner is WebSocketException;
    if (status == 401 || badResponse) {
      final needsCode = await _isTwoFactorEnabled();
      if (_disposed || current != _generation || !_isActive) return;
      if (needsCode) {
        _twoFactorHint = usedCode ? l10n.terminalTwoFactorInvalid : null;
        _setPhase(TerminalPhase.failed(l10n.terminalTwoFactorNeeded));
        _presentTwoFactorPrompt();
        return;
      }
      if (status == 401) {
        _failUnauthorized();
        return;
      }
    }
    _setPhase(TerminalPhase.failed(_describeError(error)));
  }

  void _failUnauthorized() {
    _setPhase(TerminalPhase.failed(l10n.terminalUnauthorized));
    onUnauthorized?.call();
  }

  Future<bool> _isTwoFactorEnabled() async {
    // API Key 免两步验证
    if (client.instance.authMode == AuthMode.apiKey) return false;
    final cached = _twoFactorEnabled;
    if (cached != null) return cached;
    try {
      final me = asMap(await client.call('common:getMe'));
      final enabled = asBool(me['2fa_enabled']) ?? false;
      _twoFactorEnabled = enabled;
      return enabled;
    } catch (_) {
      return false;
    }
  }

  void _presentTwoFactorPrompt() {
    // 等上一个弹窗完全收起后再弹出
    Timer(const Duration(milliseconds: 350), () async {
      if (_disposed || !_isActive) return;
      final prompt = onTwoFactorRequired;
      final code = prompt == null ? null : await prompt(_twoFactorHint);
      if (_disposed || !_isActive) return;
      if (code == null) {
        cancelTwoFactor();
      } else {
        submitTwoFactorCode(code);
      }
    });
  }

  void _scheduleAutoReconnect(String message) {
    final id = _requestId;
    if (!_isActive || id == null || _retryAttempt >= maxAutoRetries) {
      _setPhase(TerminalPhase.disconnected(message));
      return;
    }
    _retryAttempt += 1;
    final attempt = _retryAttempt;
    _setPhase(TerminalPhase.reconnecting(attempt));
    final delay = math.min(math.pow(2, attempt - 1).toInt(), 8);
    _retryTimer = Timer(Duration(seconds: delay), () {
      _retryTimer = null;
      if (_disposed || !_isActive || _requestId != id) return;
      _connect(reattach: id);
    });
  }

  void _cancelRetry() {
    _retryTimer?.cancel();
    _retryTimer = null;
  }

  /// 关闭当前连接。web_socket 只接受 1000 或 3000-4999 的关闭码，断开保留会话时不带关闭码。
  void _closeSocket({int? code}) {
    _generation++;
    final subscription = _subscription;
    _subscription = null;
    if (subscription != null) unawaited(subscription.cancel());
    _stopHeartbeat();
    final socket = _socket;
    _socket = null;
    if (socket != null) _closeSink(socket, code);
    _socketAssigned = false;
    _lastSentSize = null;
    _pendingHeartbeats.clear();
    _failTmuxPending();
    if (_latencyMs != null) {
      _latencyMs = null;
      _changed();
    }
  }

  static void _closeSink(WebSocketChannel socket, int? code) {
    try {
      unawaited(socket.sink.close(code).then((_) {}, onError: (_) {}));
    } catch (_) {}
  }

  static int? _httpStatusOf(Object? error) {
    final inner = error is WebSocketChannelException ? error.inner : error;
    return inner is WebSocketException ? inner.httpStatusCode : null;
  }

  String _describeError(Object? error) {
    final inner = error is WebSocketChannelException ? (error.inner ?? error) : error;
    if (inner == null) return l10n.terminalConnectionLost;
    if (inner is TimeoutException) return l10n.terminalTimeout;
    if (inner is WebSocketException) {
      final status = inner.httpStatusCode;
      return status == null ? l10n.terminalConnectionLost : 'HTTP $status';
    }
    if (inner is SocketException) {
      final os = inner.osError?.message ?? '';
      return l10n.terminalNetworkError(os.isNotEmpty ? os : inner.message);
    }
    if (inner is HandshakeException) return l10n.terminalNetworkError(inner.message);
    if (inner is HttpException) return l10n.terminalNetworkError(inner.message);
    if (inner is WebSocketChannelException) return l10n.terminalConnectionLost;
    return inner.toString();
  }

  // MARK: - 心跳

  void _startHeartbeat() {
    _heartbeatTimer?.cancel();
    final current = _generation;
    _heartbeatTimer = Timer.periodic(heartbeatInterval, (timer) {
      if (_disposed || _generation != current) {
        timer.cancel();
        return;
      }
      _sendHeartbeat();
    });
  }

  void _stopHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
  }

  /// 心跳由客户端发起（{type: heartbeat, id}），被控端原样回送，用来计算往返延迟；
  /// 收到服务端的 heartbeat 不需要应答。WebSocket ping 由 pingInterval 自动发送。
  void _sendHeartbeat() {
    if (_socket == null || !_socketAssigned) return;
    _heartbeatSeq += 1;
    final id = '$_heartbeatSeq';
    final now = _clock.elapsedMilliseconds;
    _pendingHeartbeats.removeWhere((_, sentAt) => now - sentAt >= 60000);
    _pendingHeartbeats[id] = now;
    _sendControl({'type': 'heartbeat', 'id': id});
  }

  // MARK: - 发送

  void _sendInput(List<int> bytes) {
    final socket = _socket;
    if (bytes.isEmpty || socket == null || !_socketAssigned) return;
    socket.sink.add(bytes is Uint8List ? bytes : Uint8List.fromList(bytes));
  }

  void _sendControl(Map<String, Object> object) {
    _socket?.sink.add(jsonEncode(object));
  }

  // MARK: - 终端输出

  ByteConversionSink _newDecoder() =>
      const Utf8Decoder(allowMalformed: true).startChunkedConversion(_TerminalWriteSink(_write));

  void _write(String text) {
    if (text.isEmpty) return;
    terminal.write(text);
  }

  void _writeNotice(String message) {
    _hasWrittenOutput = true;
    terminal.write('\r\n\x1b[0m\x1b[90m[$message]\x1b[0m\r\n');
  }

  /// 新建会话前清空屏幕与回滚缓冲
  void _clearTerminal() {
    if (!_hasWrittenOutput) return;
    _hasWrittenOutput = false;
    terminal.write('\x1b[0m\x1b[2J\x1b[3J\x1b[H');
  }

  void _autoFocusOnce() {
    if (_didAutoFocus) return;
    _didAutoFocus = true;
    onFocusKeyboard?.call();
  }

  void _setPhase(TerminalPhase value) {
    if (_phase == value) return;
    _phase = value;
    _changed();
  }

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  @override
  void inputChanged() => _changed();

  @override
  void sendInput(List<int> bytes) => _sendInput(bytes);

  static String _randomUuid() {
    final r = math.Random.secure();
    String hex(int n) => List.generate(n, (_) => r.nextInt(16).toRadixString(16)).join();
    return '${hex(8)}-${hex(4)}-4${hex(3)}-${(8 + r.nextInt(4)).toRadixString(16)}${hex(3)}-${hex(12)}';
  }
}

/// 把 UTF-8 解码后的文本直接写进终端（解码器会缓存被拆开的多字节字符）
class _TerminalWriteSink implements Sink<String> {
  _TerminalWriteSink(this._onData);

  final void Function(String) _onData;

  @override
  void add(String data) => _onData(data);

  @override
  void close() {}
}
