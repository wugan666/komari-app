import 'package:flutter/foundation.dart';

/// 一次带外执行 `tmux <args>` 的结果，以及当时对这个终端的了解。
///
/// 带外：不往终端里打字。节点终端由被控端在终端会话的控制通道里代为执行，SSH 走同一条连接上的第二个通道。
@immutable
class TmuxResult {
  const TmuxResult({required this.code, this.out = '', this.err = '', this.tty, this.foreground, this.foregroundPid});

  /// tmux 的退出码；没能运行（未安装、超时）时为 -1（SSH 上未安装是 127）
  final int code;
  final String out;
  final String err;

  /// 这个终端的 PTY（/dev/pts/N），未知为 null
  final String? tty;

  /// 终端前台进程名，未知为 null
  final String? foreground;
  final int? foregroundPid;

  bool get ok => code == 0;
}

@immutable
class TmuxPane {
  const TmuxPane({
    required this.id,
    required this.index,
    required this.active,
    required this.left,
    required this.top,
    required this.width,
    required this.height,
    required this.dead,
    required this.inMode,
    required this.command,
    required this.path,
    required this.title,
  });

  /// `%3`
  final String id;
  final int index;
  final bool active;
  final int left;
  final int top;
  final int width;
  final int height;
  final bool dead;

  /// 处于滚动查看 / 复制模式
  final bool inMode;
  final String command;
  final String path;
  final String title;

  /// 目录的最后一段，家目录之类的显示成路径本身
  String get folder {
    final trimmed = path.endsWith('/') && path.length > 1 ? path.substring(0, path.length - 1) : path;
    final slash = trimmed.lastIndexOf('/');
    return slash < 0 || trimmed.length == 1 ? trimmed : trimmed.substring(slash + 1);
  }
}

@immutable
class TmuxWindow {
  const TmuxWindow({
    required this.id,
    required this.sessionId,
    required this.index,
    required this.active,
    required this.name,
    required this.zoomed,
    required this.width,
    required this.height,
    required this.bell,
    required this.activity,
    required this.panes,
  });

  /// `@5`
  final String id;
  final String sessionId;
  final int index;

  /// 是所在会话的当前窗口
  final bool active;
  final String name;
  final bool zoomed;
  final int width;
  final int height;
  final bool bell;
  final bool activity;
  final List<TmuxPane> panes;

  TmuxPane? get activePane {
    for (final pane in panes) {
      if (pane.active) return pane;
    }
    return panes.isEmpty ? null : panes.first;
  }
}

@immutable
class TmuxSession {
  const TmuxSession({
    required this.id,
    required this.name,
    required this.attached,
    required this.created,
    required this.activity,
    required this.windows,
  });

  /// `$1`
  final String id;
  final String name;

  /// 接入的客户端数
  final int attached;
  final DateTime? created;
  final DateTime? activity;
  final List<TmuxWindow> windows;

  TmuxWindow? get activeWindow {
    for (final window in windows) {
      if (window.active) return window;
    }
    return windows.isEmpty ? null : windows.first;
  }
}

@immutable
class TmuxClient {
  const TmuxClient({required this.tty, required this.pid, required this.sessionId});

  final String tty;
  final int pid;
  final String sessionId;
}

enum TmuxServerState {
  /// 服务器上没有 tmux
  notInstalled,

  /// 装了 tmux，但没有会话在运行
  noSessions,
  running,
}

/// 查询失败（不是“没装”或“没有会话”）
class TmuxQueryException implements Exception {
  const TmuxQueryException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// 服务器上 tmux 的全貌：会话、窗口、窗格，以及这个终端接在哪里。
@immutable
class TmuxSnapshot {
  const TmuxSnapshot({
    required this.state,
    this.sessions = const [],
    this.clients = const [],
    this.client,
    this.mouse,
    this.foreground,
    this.contextKnown = false,
  });

  final TmuxServerState state;
  final List<TmuxSession> sessions;
  final List<TmuxClient> clients;

  /// 这个终端对应的 tmux 客户端；没有接入任何会话时为 null
  final TmuxClient? client;

  /// tmux 的 mouse 选项（触摸操作），旧版 tmux 没有这个选项时为 null
  final bool? mouse;

  /// 终端前台进程名
  final String? foreground;

  /// 知道这个终端的 PTY 或前台进程（能确定它有没有接入 tmux）
  final bool contextKnown;

  bool get attached => client != null;

  /// 这个终端接入的会话
  TmuxSession? get current {
    final id = client?.sessionId;
    if (id == null) return null;
    for (final session in sessions) {
      if (session.id == id) return session;
    }
    return null;
  }

  TmuxWindow? get currentWindow => current?.activeWindow;

  TmuxPane? get currentPane => currentWindow?.activePane;

  static const _shells = {'bash', 'zsh', 'sh', 'fish', 'dash', 'ash', 'ksh', 'tcsh', 'csh', 'busybox', 'nu', 'xonsh'};

  /// 前台是 Shell（可以往里输入 tmux 命令）。不知道前台是什么时，看终端有没有在备用屏幕里。
  bool atShell({required bool altBuffer}) {
    final process = foreground;
    if (process == null || process.isEmpty) return !altBuffer;
    final name = process.split('/').last.replaceFirst(RegExp(r'^-'), '');
    return _shells.contains(name);
  }

  // MARK: - 查询与解析

  static const _sessionFormat =
      'S\t#{session_id}\t#{session_attached}\t#{session_created}\t#{session_activity}\t#{session_name}';
  static const _windowFormat =
      'W\t#{session_id}\t#{window_id}\t#{window_index}\t#{window_active}\t#{window_zoomed_flag}\t#{window_width}'
      '\t#{window_height}\t#{window_bell_flag}\t#{window_activity_flag}\t#{window_name}';
  static const _paneFormat =
      'P\t#{window_id}\t#{pane_id}\t#{pane_index}\t#{pane_active}\t#{pane_left}\t#{pane_top}\t#{pane_width}'
      '\t#{pane_height}\t#{pane_dead}\t#{pane_in_mode}\t#{pane_current_command}\t#{pane_current_path}\t#{pane_title}';
  static const _clientFormat = 'C\t#{client_tty}\t#{client_pid}\t#{session_id}';

  /// 一次调用取回全部状态。每行以类型字母开头、制表符分隔，自由文本放在行尾；
  /// 最后一行没有前缀，是 mouse 选项的值（旧版没有这个选项，命令在那里出错，前面的输出不受影响）。
  static const queryArgs = <String>[
    '-u',
    'list-sessions', '-F', _sessionFormat, //
    ';', 'list-windows', '-a', '-F', _windowFormat,
    ';', 'list-panes', '-a', '-F', _paneFormat,
    ';', 'list-clients', '-F', _clientFormat,
    ';', 'show-options', '-gv', 'mouse',
  ];

  /// [altBuffer]：终端正在备用屏幕里（全屏程序）。只在完全不知道 PTY 和前台进程时用来猜测是否已接入。
  static TmuxSnapshot parse(TmuxResult result, {bool altBuffer = false}) {
    final contextKnown = (result.tty?.isNotEmpty ?? false) || (result.foreground?.isNotEmpty ?? false);
    final lines = result.out.split('\n');
    final hasSessions = lines.any((line) => line.startsWith('S\t'));
    if (!hasSessions) {
      final err = result.err.toLowerCase();
      final missing =
          result.code == 127 ||
          ((result.code == -1 || result.code == 126) && err.contains('not found')) ||
          err.contains('tmux: not found') ||
          err.contains('command not found');
      if (missing) {
        return TmuxSnapshot(
          state: TmuxServerState.notInstalled,
          foreground: result.foreground,
          contextKnown: contextKnown,
        );
      }
      final noServer =
          result.ok ||
          err.contains('no server running') ||
          err.contains('error connecting to') ||
          err.contains('failed to connect to server') ||
          err.contains('no sessions');
      if (!noServer) {
        throw TmuxQueryException(result.err.isEmpty ? 'tmux exited with ${result.code}' : result.err.trim());
      }
      return TmuxSnapshot(state: TmuxServerState.noSessions, foreground: result.foreground, contextKnown: contextKnown);
    }

    final sessions = <_SessionRow>[];
    final windows = <_WindowRow>[];
    final panesByWindow = <String, List<TmuxPane>>{};
    final clients = <TmuxClient>[];
    bool? mouse;
    for (final line in lines) {
      if (line.isEmpty) continue;
      final f = line.split('\t');
      switch (f.first) {
        case 'S' when f.length >= 6:
          sessions.add(
            _SessionRow(
              id: f[1],
              attached: int.tryParse(f[2]) ?? 0,
              created: _time(f[3]),
              activity: _time(f[4]),
              name: f.sublist(5).join('\t'),
            ),
          );
        case 'W' when f.length >= 11:
          windows.add(
            _WindowRow(
              sessionId: f[1],
              id: f[2],
              index: int.tryParse(f[3]) ?? 0,
              active: f[4] == '1',
              zoomed: f[5] == '1',
              width: int.tryParse(f[6]) ?? 0,
              height: int.tryParse(f[7]) ?? 0,
              bell: f[8] == '1',
              activity: f[9] == '1',
              name: f.sublist(10).join('\t'),
            ),
          );
        case 'P' when f.length >= 12:
          final list = panesByWindow.putIfAbsent(f[1], () => []);
          // 一个窗口挂在几个会话里时，list-panes -a 会把它的窗格各列一遍
          if (list.any((pane) => pane.id == f[2])) continue;
          list.add(
            TmuxPane(
              id: f[2],
              index: int.tryParse(f[3]) ?? 0,
              active: f[4] == '1',
              left: int.tryParse(f[5]) ?? 0,
              top: int.tryParse(f[6]) ?? 0,
              width: int.tryParse(f[7]) ?? 0,
              height: int.tryParse(f[8]) ?? 0,
              dead: f[9] == '1',
              inMode: f[10] == '1',
              command: f[11],
              path: f.length > 12 ? f[12] : '',
              title: f.length > 13 ? f.sublist(13).join('\t') : '',
            ),
          );
        case 'C' when f.length >= 4:
          clients.add(TmuxClient(tty: f[1], pid: int.tryParse(f[2]) ?? 0, sessionId: f[3]));
        case 'on' when f.length == 1:
          mouse = true;
        case 'off' when f.length == 1:
          mouse = false;
      }
    }

    final built = [
      for (final s in sessions)
        TmuxSession(
          id: s.id,
          name: s.name,
          attached: s.attached,
          created: s.created,
          activity: s.activity,
          windows: [
            for (final w in windows.where((w) => w.sessionId == s.id).toList()..sort((a, b) => a.index - b.index))
              TmuxWindow(
                id: w.id,
                sessionId: s.id,
                index: w.index,
                active: w.active,
                name: w.name,
                zoomed: w.zoomed,
                width: w.width,
                height: w.height,
                bell: w.bell,
                activity: w.activity,
                panes: List.unmodifiable(
                  (panesByWindow[w.id] ?? const <TmuxPane>[]).toList()..sort((a, b) => a.index - b.index),
                ),
              ),
          ],
        ),
    ]..sort((a, b) => _compareNames(a.name, b.name));

    TmuxClient? client;
    final tty = result.tty;
    final pid = result.foregroundPid;
    if (tty != null && tty.isNotEmpty) {
      client = clients.where((c) => c.tty == tty).firstOrNull;
    } else if (pid != null && pid > 0) {
      client = clients.where((c) => c.pid == pid).firstOrNull;
    } else if (!contextKnown && altBuffer && clients.length == 1) {
      // 既不知道 PTY 也不知道前台进程（非 Linux 的 SSH 服务器）：
      // 终端在全屏程序里、而且只有一个客户端接着，那就是它
      client = clients.single;
    }
    return TmuxSnapshot(
      state: TmuxServerState.running,
      sessions: List.unmodifiable(built),
      clients: List.unmodifiable(clients),
      client: client,
      mouse: mouse,
      foreground: result.foreground,
      contextKnown: contextKnown,
    );
  }

  static DateTime? _time(String seconds) {
    final value = int.tryParse(seconds);
    return value == null || value <= 0 ? null : DateTime.fromMillisecondsSinceEpoch(value * 1000);
  }

  /// 按名称排序，数字名（tmux 默认的 0、1、2）按数值
  static int _compareNames(String a, String b) {
    final x = int.tryParse(a);
    final y = int.tryParse(b);
    if (x != null && y != null) return x.compareTo(y);
    return a.toLowerCase().compareTo(b.toLowerCase());
  }
}

class _SessionRow {
  _SessionRow({
    required this.id,
    required this.attached,
    required this.created,
    required this.activity,
    required this.name,
  });

  final String id;
  final int attached;
  final DateTime? created;
  final DateTime? activity;
  final String name;
}

class _WindowRow {
  _WindowRow({
    required this.sessionId,
    required this.id,
    required this.index,
    required this.active,
    required this.zoomed,
    required this.width,
    required this.height,
    required this.bell,
    required this.activity,
    required this.name,
  });

  final String sessionId;
  final String id;
  final int index;
  final bool active;
  final bool zoomed;
  final int width;
  final int height;
  final bool bell;
  final bool activity;
  final String name;
}
