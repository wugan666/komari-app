/// 本地终端的命令行解析：按 shell 规则切分参数，再按 OpenSSH 的写法解析 `ssh`。
library;

/// 参数解析失败，[message] 直接显示在终端里
class SshUsageException implements Exception {
  const SshUsageException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// 按 shell 规则切分一行命令：空白分隔，支持单引号、双引号和反斜杠转义。
List<String> splitCommandLine(String line) {
  final args = <String>[];
  final current = StringBuffer();
  var inWord = false;
  String? quote;
  for (var i = 0; i < line.length; i++) {
    final c = line[i];
    if (quote == "'") {
      if (c == "'") {
        quote = null;
      } else {
        current.write(c);
      }
      continue;
    }
    if (quote == '"') {
      if (c == '"') {
        quote = null;
      } else if (c == r'\' && i + 1 < line.length && r'"\$`'.contains(line[i + 1])) {
        current.write(line[++i]);
      } else {
        current.write(c);
      }
      continue;
    }
    if (c == ' ' || c == '\t') {
      if (inWord) {
        args.add(current.toString());
        current.clear();
        inWord = false;
      }
      continue;
    }
    inWord = true;
    if (c == "'" || c == '"') {
      quote = c;
    } else if (c == r'\' && i + 1 < line.length) {
      current.write(line[++i]);
    } else {
      current.write(c);
    }
  }
  if (quote != null) throw const SshUsageException('unexpected end of line: unterminated quote');
  if (inWord) args.add(current.toString());
  return args;
}

/// 解析出的连接目标
class SshTarget {
  const SshTarget({
    required this.host,
    this.user = defaultUser,
    this.port = 22,
    this.identity,
    this.command,
    this.forceTty = false,
  });

  /// 没写用户名时用 root（手机上没有“本机用户名”可以沿用）
  static const defaultUser = 'root';

  final String user;
  final String host;
  final int port;

  /// -i 指定的密钥名（App 里保存的密钥），不指定时依次尝试全部密钥
  final String? identity;

  /// 远程命令；为空时打开交互式 shell
  final String? command;

  /// -t：远程命令也分配终端
  final bool forceTty;

  /// 用于显示，如 root@1.2.3.4、root@[2001:db8::1]:2222
  String get display {
    final h = host.contains(':') ? '[$host]' : host;
    return port == 22 ? '$user@$host' : '$user@$h:$port';
  }

  /// 重新连接用的参数，如 root@1.2.3.4、-p 2222 root@1.2.3.4
  String get sshArgs => port == 22 ? '$user@$host' : '-p $port $user@$host';

  @override
  bool operator ==(Object other) =>
      other is SshTarget &&
      other.user == user &&
      other.host == host &&
      other.port == port &&
      other.identity == identity &&
      other.command == command &&
      other.forceTty == forceTty;

  @override
  int get hashCode => Object.hash(user, host, port, identity, command, forceTty);

  @override
  String toString() => 'SshTarget($display, identity: $identity, command: $command)';
}

/// 不带参数、可以忽略的开关
const _ignoredFlags = {'4', '6', 'A', 'a', 'C', 'g', 'K', 'k', 'q', 'T', 'v', 'X', 'x', 'Y', 'y'};

/// 带参数、可以忽略的选项（加密算法、转义字符等）
const _ignoredWithArg = {'b', 'B', 'c', 'e', 'E', 'F', 'm'};

/// 带参数、不支持的选项（端口转发、跳板机等）
const _unsupportedWithArg = {'D', 'I', 'J', 'L', 'O', 'Q', 'R', 'S', 'w', 'W'};

/// 解析 `ssh` 之后的参数。支持：
/// `ssh [-p port] [-l user] [-i key] [-o Port=… | User=… | IdentityFile=…] [-t] [user@]host [command]`，
/// 选项也可以写在主机后面（与 OpenSSH 相同），以及 `ssh://user@host:port` 和 `user@host:port`。
SshTarget parseSshArgs(List<String> args, {String command = 'ssh'}) {
  String? user;
  String? optionUser;
  int? port;
  String? identity;
  String? destination;
  var tty = false;
  var i = 0;
  var optionsDone = false;

  int parsePort(String value) {
    final n = int.tryParse(value);
    if (n == null || n < 1 || n > 65535) throw SshUsageException('$command: Bad port \'$value\'');
    return n;
  }

  void applyOption(String text) {
    final match = RegExp(r'^\s*([A-Za-z]+)\s*(?:=|\s)\s*(.*?)\s*$').firstMatch(text);
    if (match == null) throw SshUsageException('$command: invalid option: -o $text');
    final value = match.group(2)!;
    switch (match.group(1)!.toLowerCase()) {
      case 'port':
        port = parsePort(value);
      case 'user':
        optionUser = value;
      case 'identityfile':
        identity = value;
      default:
        // 其余选项（StrictHostKeyChecking、ServerAliveInterval 等）不影响连接，忽略
        break;
    }
  }

  while (i < args.length) {
    final arg = args[i];
    if (optionsDone || !arg.startsWith('-') || arg == '-') {
      if (destination != null) break; // 剩下的是远程命令
      destination = arg;
      i++;
      continue;
    }
    if (arg == '--') {
      optionsDone = true;
      i++;
      continue;
    }
    // -p22、-tt、-4v 这类合写
    var j = 1;
    while (j < arg.length) {
      final flag = arg[j];
      if (flag == 't') {
        tty = true;
        j++;
        continue;
      }
      if (_ignoredFlags.contains(flag)) {
        j++;
        continue;
      }
      if (flag == 'p' ||
          flag == 'l' ||
          flag == 'i' ||
          flag == 'o' ||
          _ignoredWithArg.contains(flag) ||
          _unsupportedWithArg.contains(flag)) {
        String value;
        if (j + 1 < arg.length) {
          value = arg.substring(j + 1);
        } else if (i + 1 < args.length) {
          value = args[++i];
        } else {
          throw SshUsageException('$command: option requires an argument -- $flag');
        }
        switch (flag) {
          case 'p':
            port = parsePort(value);
          case 'l':
            user = value;
          case 'i':
            identity = value;
          case 'o':
            applyOption(value);
          default:
            if (_unsupportedWithArg.contains(flag)) throw SshUsageException('$command: -$flag is not supported here');
        }
        break;
      }
      throw SshUsageException('$command: unknown option -- $flag');
    }
    i++;
  }

  if (destination == null || destination.isEmpty) {
    throw SshUsageException('usage: $command [-p port] [-i key] [user@]host [command]');
  }
  final remaining = args.sublist(i);

  var host = destination;
  int? destPort;
  if (host.startsWith('ssh://')) {
    host = host.substring(6);
    if (host.endsWith('/')) host = host.substring(0, host.length - 1);
  }
  final at = host.lastIndexOf('@');
  if (at >= 0) {
    user = host.substring(0, at);
    host = host.substring(at + 1);
  }
  if (host.startsWith('[')) {
    final end = host.indexOf(']');
    if (end < 0) throw SshUsageException('$command: invalid address \'$destination\'');
    final rest = host.substring(end + 1);
    host = host.substring(1, end);
    if (rest.startsWith(':')) {
      destPort = parsePort(rest.substring(1));
    } else if (rest.isNotEmpty) {
      throw SshUsageException('$command: invalid address \'$destination\'');
    }
  } else if (':'.allMatches(host).length == 1) {
    // host:port（OpenSSH 不认，但很多人这样写）；IPv6 有多个冒号，不受影响
    final colon = host.indexOf(':');
    destPort = parsePort(host.substring(colon + 1));
    host = host.substring(0, colon);
  }
  if (host.isEmpty || RegExp(r'[\s/\\]').hasMatch(host)) {
    throw SshUsageException('$command: Could not resolve hostname \'$destination\'');
  }
  final finalUser = (user?.isNotEmpty ?? false)
      ? user!
      : (optionUser?.isNotEmpty ?? false)
      ? optionUser!
      : null;
  return SshTarget(
    host: host,
    user: finalUser ?? SshTarget.defaultUser,
    port: destPort ?? port ?? 22,
    identity: identity,
    command: remaining.isEmpty ? null : remaining.join(' '),
    forceTty: tty,
  );
}

/// `ssh-keygen -R host` 等的主机参数：host、host:port、[host]:port
(String, int) parseHostAndPort(String text) {
  if (text.startsWith('[')) {
    final end = text.indexOf(']');
    if (end > 0) {
      final rest = text.substring(end + 1);
      final port = rest.startsWith(':') ? int.tryParse(rest.substring(1)) : null;
      return (text.substring(1, end), port ?? 22);
    }
  }
  if (':'.allMatches(text).length == 1) {
    final colon = text.indexOf(':');
    final port = int.tryParse(text.substring(colon + 1));
    if (port != null) return (text.substring(0, colon), port);
  }
  return (text, 22);
}
