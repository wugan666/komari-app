import 'package:flutter/foundation.dart';
import 'package:xterm/xterm.dart';

import 'tmux_model.dart';

/// 终端能不能带外查询 tmux
enum TmuxLink {
  /// 还没连上（或还不知道被控端支不支持）
  offline,

  /// 连上了，但这一端不支持带外查询：旧版被控端、原版 Komari，或服务器不让开第二个通道
  unsupported,
  ready,
}

/// 带外查询不可用时调用 [TmuxHost.runTmux]
class TmuxUnavailableException implements Exception {
  const TmuxUnavailableException();

  @override
  String toString() => 'tmux is not reachable';
}

/// 一个能带外运行 tmux 命令的终端会话：节点终端（被控端代为执行）和 SSH 终端（第二个通道）。
abstract interface class TmuxHost implements Listenable {
  TmuxLink get tmuxLink;

  /// 带外执行 `tmux <args>`，不经过终端画面。[tmuxLink] 不是 ready 时抛 [TmuxUnavailableException]。
  Future<TmuxResult> runTmux(List<String> args);

  /// 终端的 PTY、前台进程等；变了说明该重新查询（节点终端由被控端推送，SSH 没有，恒为 null）
  Object? get tmuxContext;

  /// 往终端里输入一行命令并回车（接入会话只能这样做：tmux 客户端得跑在这个终端里）
  void runSnippet(String command);

  Terminal get terminal;
}

/// POSIX shell 的单引号转义
String shellQuote(String value) => "'${value.replaceAll("'", r"'\''")}'";

/// SSH 上带外执行 tmux 的脚本（喂给 `sh -s`）。
///
/// 先输出一行 `\x01<tty>\t<前台进程>`：这条连接的交互终端的 PTY 和它的前台进程，用来判断终端有没有接入 tmux。
/// 做法是从自己往上找到这条连接的 sshd（同一条连接的所有通道都是它的子进程），再找它带着终端的那个子进程。
/// 只读 /proc，全是 shell 内建命令；不是 Linux 时两个字段留空。
String sshTmuxScript(List<String> args) =>
    '''
{
t=; f=; d=; p=\$\$; i=0
while [ "\$i" -lt 8 ] && [ -r "/proc/\$p/stat" ]; do
  read -r s <"/proc/\$p/stat" || break
  s=\${s##*) }; set -- \$s; p=\$2
  [ "\${p:-0}" -gt 1 ] || break
  read -r c <"/proc/\$p/comm" || break
  case \$c in sshd*|dropbear*) d=\$p; break;; esac
  i=\$((i+1))
done
if [ -n "\$d" ]; then
  for x in /proc/[0-9]*/stat; do
    read -r s <"\$x" || continue
    q=\${s%% *}; s=\${s##*) }; set -- \$s
    [ "\$2" = "\$d" ] && [ "\$5" != 0 ] || continue
    t=\$(readlink "/proc/\$q/fd/0")
    [ "\${6:-0}" -gt 0 ] && read -r f <"/proc/\$6/comm"
    break
  done
fi
} 2>/dev/null
printf '\\001%s\\t%s\\n' "\$t" "\$f"
PATH="\$PATH:/usr/local/bin:/opt/homebrew/bin:/home/linuxbrew/.linuxbrew/bin:\$HOME/.local/bin:\$HOME/bin"
exec tmux ${args.map(shellQuote).join(' ')}
''';

/// 拆出 [sshTmuxScript] 输出开头的那一行，返回 (tty, 前台进程, 其余输出)
(String?, String?, String) splitSshTmuxOutput(String stdout) {
  if (!stdout.startsWith('\x01')) return (null, null, stdout);
  final end = stdout.indexOf('\n');
  final line = end < 0 ? stdout.substring(1) : stdout.substring(1, end);
  final rest = end < 0 ? '' : stdout.substring(end + 1);
  final tab = line.indexOf('\t');
  final tty = tab < 0 ? line : line.substring(0, tab);
  final fg = tab < 0 ? '' : line.substring(tab + 1);
  return (tty.startsWith('/dev/') ? tty : null, fg.isEmpty ? null : fg, rest);
}
