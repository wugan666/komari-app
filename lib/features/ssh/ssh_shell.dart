import 'dart:async';
import 'dart:convert';
import 'dart:io' show SocketException;
import 'dart:typed_data';

import 'package:dartssh2/dartssh2.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xterm/xterm.dart';

import '../../l10n/l10n.dart';
import '../terminal/terminal_input.dart';
import '../tmux/tmux_host.dart';
import '../tmux/tmux_model.dart';
import 'line_editor.dart';
import 'ssh_command.dart';
import 'ssh_store.dart';

enum SshShellPhase { local, connecting, connected }

/// 本地终端：一个只认 ssh 等几条命令的迷你 shell，连上服务器后把终端整个交给远端。
///
/// 手机上不能运行系统的 ssh（iOS 不允许启动子进程，Android 也没有 ssh），这里用纯 Dart 的 dartssh2 实现，
/// 各平台行为一致。主机公钥按 OpenSSH 的方式首次确认（TOFU）、之后校验；密码只在登录时输入，从不保存。
class SshShellSession extends ChangeNotifier with TerminalInput implements TmuxHost {
  SshShellSession({required SharedPreferences prefs, required this.keys, required this.knownHosts}) : _prefs = prefs {
    terminal = Terminal(
      maxLines: 5000,
      onOutput: handleTerminalOutput,
      onResize: (cols, rows, _, _) => _onResize(cols, rows),
      onTitleChange: _onTitle,
      onPrivateOSC: handleCommonOsc,
    );
    _editor = LineEditor(write: terminal.write, columns: () => terminal.viewWidth, charWidth: unicodeV11.wcwidth);
    _history = List.of(prefs.getStringList(_historyKey) ?? const <String>[]);
    _historyIndex = _history.length;
  }

  static const _historyKey = 'ssh.history';
  static const _maxHistory = 100;
  static const _prompt = '\x1b[1;32mkomari\x1b[0m:\x1b[1;34m~\x1b[0m\$ ';
  static const _commands = ['ssh', 'ssh-copy-id', 'ssh-keygen', 'help', 'clear', 'history', 'exit'];

  @override
  late final Terminal terminal;
  late final LineEditor _editor;
  final SharedPreferences _prefs;
  final SshKeyStore keys;
  final SshKnownHostsStore knownHosts;
  late AppLocalizations l10n;

  late List<String> _history;
  int _historyIndex = 0;
  String _draft = '';

  SshShellPhase _phase = SshShellPhase.local;
  SshTarget? _target;
  String? _title;

  SSHSocket? _socket;
  SSHClient? _client;
  SSHSession? _session;
  final _subscriptions = <StreamSubscription<Object?>>[];

  /// 每次连接 / 取消都加一，旧连接的回调据此作废
  int _generation = 0;
  _PendingPrompt? _pending;
  bool _started = false;
  bool _disposed = false;

  /// 这条连接开不了第二个通道（服务器限制了 MaxSessions 等）：tmux 面板退回按键菜单
  bool _tmuxBlocked = false;
  Future<void> _tmuxQueue = Future.value();

  /// exit 命令或在空行按 Ctrl+D：由页面关闭
  VoidCallback? onExit;

  /// 需要输入密码、确认主机时把软键盘叫出来
  VoidCallback? onFocusKeyboard;

  SshShellPhase get phase => _phase;
  SshTarget? get target => _target;
  String? get title => _title;

  /// 最近连接过的 ssh 命令，新的在前
  List<String> get recentCommands {
    final seen = <String>{};
    final result = <String>[];
    for (final line in _history.reversed) {
      if (!line.startsWith('ssh ') || !seen.add(line)) continue;
      result.add(line);
      if (result.length == 7) break;
    }
    return result;
  }

  /// 页面布局好以后调用一次：打印欢迎信息和提示符
  void start({String? initialInput}) {
    if (_started || _disposed) return;
    _started = true;
    _println('\x1b[1m${l10n.sshWelcomeTitle}\x1b[0m');
    _println(_dim(l10n.sshWelcomeHint));
    _newPrompt(initialInput ?? '');
  }

  /// 在提示符处输入并执行一行命令（最近连接菜单）
  void runLine(String line) {
    if (_phase != SshShellPhase.local || _pending != null) return;
    _editor.replace(line);
    _submit();
  }

  /// 断开当前连接或取消正在进行的连接
  void disconnect() {
    switch (_phase) {
      case SshShellPhase.connecting:
        _cancelConnect();
      case SshShellPhase.connected:
        _closed(_generation);
      case SshShellPhase.local:
        break;
    }
  }

  @override
  void inputChanged() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    _teardown();
    super.dispose();
  }

  // MARK: - tmux
  //
  // 在同一条 SSH 连接上另开一个通道执行 tmux 命令，不往终端里打字。

  @override
  TmuxLink get tmuxLink {
    // 只在交互 shell 里提供：ssh host command 那种连接不是给人敲命令的
    if (_phase != SshShellPhase.connected || _client == null || _target?.command != null) return TmuxLink.offline;
    return _tmuxBlocked ? TmuxLink.unsupported : TmuxLink.ready;
  }

  @override
  Object? get tmuxContext => null;

  static const _tmuxTimeout = Duration(seconds: 9);
  static const _tmuxMaxOutput = 512 * 1024;

  @override
  Future<TmuxResult> runTmux(List<String> args) {
    // 一次只开一个通道，免得撞上服务器的 MaxSessions
    final result = _tmuxQueue.then((_) => _runTmux(args));
    _tmuxQueue = result.then((_) {}, onError: (_) {});
    return result;
  }

  Future<TmuxResult> _runTmux(List<String> args) async {
    final client = _client;
    final gen = _generation;
    if (client == null || tmuxLink != TmuxLink.ready) throw const TmuxUnavailableException();
    final SSHSession session;
    try {
      session = await client.execute('sh -s').timeout(_tmuxTimeout);
    } on SSHChannelOpenError {
      // 服务器不让开第二个通道（MaxSessions 1 之类）：这条连接上不再尝试
      if (gen == _generation && !_disposed && !_tmuxBlocked) {
        _tmuxBlocked = true;
        notifyListeners();
      }
      throw const TmuxUnavailableException();
    } catch (_) {
      throw const TmuxUnavailableException();
    }
    try {
      final out = BytesBuilder(copy: false);
      final err = BytesBuilder(copy: false);
      void collect(BytesBuilder into, Uint8List data) {
        if (into.length < _tmuxMaxOutput) into.add(data);
      }

      final stdoutDone = session.stdout.forEach((data) => collect(out, data));
      final stderrDone = session.stderr.forEach((data) => collect(err, data));
      session.stdin.add(utf8.encode(sshTmuxScript(args)));
      await session.stdin.close();
      await session.done.timeout(_tmuxTimeout);
      await Future.wait([stdoutDone, stderrDone]).timeout(const Duration(seconds: 3), onTimeout: () => const []);
      if (gen != _generation) throw const TmuxUnavailableException();
      final (tty, foreground, rest) = splitSshTmuxOutput(utf8.decode(out.takeBytes(), allowMalformed: true));
      return TmuxResult(
        code: session.exitCode ?? -1,
        out: rest,
        err: utf8.decode(err.takeBytes(), allowMalformed: true).trim(),
        tty: tty,
        foreground: foreground,
      );
    } finally {
      session.close();
    }
  }

  // MARK: - 输入

  @override
  void sendInput(List<int> bytes) {
    if (_disposed || bytes.isEmpty) return;
    final session = _session;
    if (_phase == SshShellPhase.connected && session != null && _pending == null) {
      session.write(Uint8List.fromList(bytes));
      return;
    }
    _handleLocalInput(utf8.decode(bytes, allowMalformed: true));
  }

  void _handleLocalInput(String data) {
    var i = 0;
    while (i < data.length) {
      final c = data.codeUnitAt(i);
      if (c == 0x1b) {
        if (i + 1 >= data.length) {
          i++;
          continue;
        }
        final next = data[i + 1];
        if (next == '[') {
          var j = i + 2;
          while (j < data.length && data.codeUnitAt(j) >= 0x20 && data.codeUnitAt(j) <= 0x3f) {
            j++;
          }
          if (j >= data.length) break;
          _onCsi(data.substring(i + 2, j), data[j]);
          i = j + 1;
        } else if (next == 'O') {
          if (i + 2 < data.length) _onCursorKey(data[i + 2], 1);
          i += 3;
        } else {
          _onAlt(next);
          i += 2;
        }
        continue;
      }
      if (c < 0x20 || c == 0x7f) {
        _onControl(c);
        i++;
        continue;
      }
      var j = i;
      while (j < data.length &&
          data.codeUnitAt(j) >= 0x20 &&
          data.codeUnitAt(j) != 0x7f &&
          data.codeUnitAt(j) != 0x1b) {
        j++;
      }
      _onText(data.substring(i, j));
      i = j;
    }
  }

  void _onText(String text) {
    final pending = _pending;
    if (pending != null) {
      pending.insert(text);
    } else if (_phase == SshShellPhase.local) {
      _editor.insert(text);
    }
  }

  void _onControl(int c) {
    final pending = _pending;
    if (pending != null) {
      if (c == 0x03 || c == 0x04) {
        // 输入密码、确认主机时按 Ctrl+C：放弃这次连接
        terminal.write('^C\r\n');
        _cancelConnect(echo: false);
      } else {
        pending.control(c);
      }
      return;
    }
    if (_phase != SshShellPhase.local) {
      if (c == 0x03) _cancelConnect();
      return;
    }
    switch (c) {
      case 0x0d || 0x0a:
        _submit();
      case 0x7f || 0x08:
        _editor.backspace();
      case 0x03:
        _editor.cancel();
        _resetHistoryNavigation();
        _newPrompt();
      case 0x04:
        if (_editor.isEmpty) {
          _editor.finish();
          _exit();
        } else {
          _editor.deleteForward();
        }
      case 0x01:
        _editor.home();
      case 0x05:
        _editor.end();
      case 0x02:
        _editor.left();
      case 0x06:
        _editor.right();
      case 0x0b:
        _editor.killToEnd();
      case 0x15:
        _editor.killToStart();
      case 0x17:
        _editor.deleteWord();
      case 0x0c:
        _editor.clearScreen();
      case 0x10:
        _historyUp();
      case 0x0e:
        _historyDown();
      case 0x09:
        _complete();
    }
  }

  void _onCsi(String params, String finalByte) {
    if (_pending != null || _phase != SshShellPhase.local) return;
    final parts = params.split(';');
    final modifier = parts.length > 1 ? int.tryParse(parts[1]) ?? 1 : 1;
    if (finalByte == '~') {
      switch (parts.first) {
        case '1' || '7':
          _editor.home();
        case '4' || '8':
          _editor.end();
        case '3':
          _editor.deleteForward();
      }
      return;
    }
    _onCursorKey(finalByte, modifier);
  }

  void _onCursorKey(String key, int modifier) {
    if (_pending != null || _phase != SshShellPhase.local) return;
    final word = modifier >= 3; // Alt / Ctrl + ←→ 按单词移动
    switch (key) {
      case 'A':
        _historyUp();
      case 'B':
        _historyDown();
      case 'C':
        word ? _editor.wordRight() : _editor.right();
      case 'D':
        word ? _editor.wordLeft() : _editor.left();
      case 'H':
        _editor.home();
      case 'F':
        _editor.end();
    }
  }

  void _onAlt(String key) {
    if (_pending != null || _phase != SshShellPhase.local) return;
    switch (key) {
      case 'b':
        _editor.wordLeft();
      case 'f':
        _editor.wordRight();
      case '\x7f':
        _editor.deleteWord();
    }
  }

  // MARK: - 历史与补全

  void _historyUp() {
    if (_historyIndex == 0) return;
    if (_historyIndex == _history.length) _draft = _editor.text;
    _historyIndex--;
    _editor.replace(_history[_historyIndex]);
  }

  void _historyDown() {
    if (_historyIndex >= _history.length) return;
    _historyIndex++;
    _editor.replace(_historyIndex == _history.length ? _draft : _history[_historyIndex]);
  }

  void _resetHistoryNavigation() {
    _historyIndex = _history.length;
    _draft = '';
  }

  void _addHistory(String line) {
    _history
      ..remove(line)
      ..add(line);
    if (_history.length > _maxHistory) _history.removeRange(0, _history.length - _maxHistory);
    _resetHistoryNavigation();
    unawaited(_prefs.setStringList(_historyKey, _history));
  }

  /// Tab：补全命令名、-i 后的密钥名、ssh 后最近连接过的主机
  void _complete() {
    final text = _editor.text;
    if (_editor.cursor != text.runes.length) return;
    final words = text.split(' ');
    final current = words.last;
    final List<String> candidates;
    if (words.length == 1) {
      candidates = _commands;
    } else if (words.length >= 2 && words[words.length - 2] == '-i') {
      candidates = [for (final key in keys.keys) key.name];
    } else if (words.first == 'ssh' || words.first == 'ssh-copy-id') {
      candidates = {
        for (final line in _history)
          if (line.startsWith('ssh ')) ...line.split(' ').skip(1).where((w) => w.contains('@')),
      }.toList();
    } else {
      return;
    }
    final matches = candidates.where((c) => c.startsWith(current)).toList();
    if (matches.isEmpty) return;
    if (matches.length == 1) {
      _editor.insert('${matches.single.substring(current.length)} ');
      return;
    }
    var prefix = matches.first;
    for (final m in matches.skip(1)) {
      var n = 0;
      while (n < prefix.length && n < m.length && prefix[n] == m[n]) {
        n++;
      }
      prefix = prefix.substring(0, n);
    }
    if (prefix.length > current.length) {
      _editor.insert(prefix.substring(current.length));
      return;
    }
    final line = _editor.finish();
    _println(matches.join('  '));
    _editor.start(_prompt, text: line);
  }

  // MARK: - 命令

  void _submit() {
    final line = _editor.finish().trim();
    _resetHistoryNavigation();
    if (line.isEmpty) {
      _newPrompt();
      return;
    }
    _addHistory(line);
    unawaited(_run(line));
  }

  Future<void> _run(String line) async {
    final List<String> args;
    try {
      args = splitCommandLine(line);
    } on SshUsageException catch (e) {
      _println('komari: ${e.message}');
      _newPrompt();
      return;
    }
    if (args.isEmpty) {
      _newPrompt();
      return;
    }
    final command = args.first;
    try {
      switch (command) {
        case 'ssh':
          await _connect(parseSshArgs(args.sublist(1)));
        case 'ssh-copy-id':
          await _copyId(parseSshArgs(args.sublist(1), command: command));
        case 'ssh-keygen':
          await _keygen(args.sublist(1));
          _newPrompt();
        case 'help' || '?':
          _help();
          _newPrompt();
        case 'clear' || 'cls':
          terminal.write('\x1b[H\x1b[2J\x1b[3J');
          _newPrompt();
        case 'history':
          if (args.length > 1 && args[1] == '-c') {
            _history.clear();
            _resetHistoryNavigation();
            unawaited(_prefs.remove(_historyKey));
          } else {
            for (final (i, entry) in _history.indexed) {
              _println('${(i + 1).toString().padLeft(4)}  $entry');
            }
          }
          _newPrompt();
        case 'exit' || 'quit' || 'logout':
          _exit();
        case 'echo':
          _println(args.skip(1).join(' '));
          _newPrompt();
        default:
          _println('komari: ${l10n.sshCommandNotFound(command)}');
          _newPrompt();
      }
    } on SshUsageException catch (e) {
      _println(e.message);
      _newPrompt();
    } on SshKeyStoreException catch (e) {
      _println('komari: ${l10n.sshKeyStoreUnavailable('${e.cause}')}');
      _newPrompt();
    }
  }

  void _exit() {
    final exit = onExit;
    if (exit != null) {
      exit();
    } else {
      _newPrompt();
    }
  }

  void _help() {
    void entry(String usage, String description) {
      _println('  \x1b[1m$usage\x1b[0m');
      _println(_dim('      $description'));
    }

    _println(l10n.sshHelpTitle);
    entry('ssh [-p port] [-i key] [user@]host [command]', l10n.sshHelpSsh);
    entry('ssh-copy-id [-i key] [user@]host', l10n.sshHelpCopyId);
    entry('ssh-keygen [-f name]', l10n.sshHelpKeygen);
    entry('ssh-keygen -l', l10n.sshHelpKeygenList);
    entry('ssh-keygen -R host', l10n.sshHelpKeygenRemove);
    entry('history [-c]', l10n.sshHelpHistory);
    entry('clear', l10n.sshHelpClear);
    entry('exit', l10n.sshHelpExit);
    _println(_dim(l10n.sshHelpKeys));
  }

  Future<void> _keygen(List<String> args) async {
    String? remove;
    String? name;
    var list = false;
    for (var i = 0; i < args.length; i++) {
      switch (args[i]) {
        case '-R' when i + 1 < args.length:
          remove = args[++i];
        case '-f' when i + 1 < args.length:
          name = args[++i];
        case '-t' when i + 1 < args.length:
          final type = args[++i].toLowerCase();
          if (type != 'ed25519') {
            _println(l10n.sshKeygenOnlyEd25519);
            return;
          }
        case '-C' when i + 1 < args.length:
          i++; // 注释就用密钥名
        case '-l':
          list = true;
        case '-q' || '-N' || '':
          break;
        default:
          _println('usage: ssh-keygen [-f name] | -l | -R host');
          return;
      }
    }
    if (remove != null) {
      final (host, port) = parseHostAndPort(remove);
      final removed = await knownHosts.remove(host, port);
      _println(removed > 0 ? l10n.sshKnownHostRemoved(remove) : l10n.sshKnownHostNotFound(remove));
      return;
    }
    final all = await keys.load();
    if (list) {
      if (all.isEmpty) _println(l10n.sshNoKeys);
      for (final key in all) {
        _println('${key.typeLabel} ${key.fingerprint} ${key.name}${key.encrypted ? ' (${l10n.sshKeyEncrypted})' : ''}');
      }
      return;
    }
    final keyName = name ?? keys.freeName();
    if (!SshKeyStore.namePattern.hasMatch(keyName)) {
      _println(l10n.sshKeyNameInvalid);
      return;
    }
    if (keys.byName(keyName) != null) {
      _println(l10n.sshKeyExists(keyName));
      return;
    }
    _println('Generating public/private ed25519 key pair.');
    final key = await keys.generate(keyName);
    _println(l10n.sshKeySaved(key.name));
    _println('The key fingerprint is: ${key.fingerprint}');
    _println(l10n.sshPublicKeyLabel);
    _println(key.publicKey);
    _println(_dim(l10n.sshKeygenNext(key.name)));
  }

  // MARK: - SSH

  SSHPtyConfig _pty() => SSHPtyConfig(width: terminal.viewWidth, height: terminal.viewHeight);

  Future<void> _connect(SshTarget target) async {
    final client = await _open(target);
    if (client == null) return;
    final gen = _generation;
    final command = target.command;
    // 远程命令默认不分配终端（与 OpenSSH 相同），输出里的 \n 要补成 \r\n
    final raw = command != null && !target.forceTty;
    try {
      final session = command == null
          ? await client.shell(pty: _pty())
          : await client.execute(command, pty: raw ? null : _pty());
      if (gen != _generation) {
        session.close();
        return;
      }
      _session = session;
      _setPhase(SshShellPhase.connected);
      void output(String text) => terminal.write(raw ? text.replaceAll('\r\n', '\n').replaceAll('\n', '\r\n') : text);
      const decoder = Utf8Decoder(allowMalformed: true);
      _subscriptions
        ..add(session.stdout.cast<List<int>>().transform(decoder).listen(output))
        ..add(session.stderr.cast<List<int>>().transform(decoder).listen(output));
      unawaited(session.done.then((_) => _closedSoon(gen), onError: (Object e) => _closedSoon(gen, error: e)));
      unawaited(client.done.then((_) => _closedSoon(gen), onError: (Object e) => _closedSoon(gen, error: e)));
    } catch (e) {
      if (gen != _generation) return;
      _generation++;
      _println('ssh: $e');
      _teardown();
      _setPhase(SshShellPhase.local);
      _newPrompt();
    }
  }

  /// 建立连接并登录；失败或被取消时已经打印原因、回到提示符，返回 null
  Future<SSHClient?> _open(SshTarget target) async {
    final gen = ++_generation;
    _target = target;
    _setPhase(SshShellPhase.connecting);
    final identities = await _identities(target, gen);
    if (gen != _generation) return null;
    final where = target.port == 22 ? target.host : '${target.host}:${target.port}';
    _println(_dim(l10n.sshConnecting(where)));
    var hostKeyRejected = false;
    try {
      final socket = await SSHSocket.connect(target.host, target.port, timeout: const Duration(seconds: 15));
      if (gen != _generation) {
        socket.destroy();
        return null;
      }
      _socket = socket;
      var passwordTries = 0;
      final client = SSHClient(
        socket,
        username: target.user,
        identities: identities,
        onVerifyHostKeyBlob: (type, fingerprint, hostKey) async {
          final ok = await _verifyHostKey(target, fingerprint, hostKey, gen);
          if (!ok) hostKeyRejected = true;
          return ok;
        },
        onPasswordRequest: () {
          if (gen != _generation) return null;
          if (passwordTries++ > 0) _println('Permission denied, please try again.');
          return _ask("${target.user}@${target.host}'s password: ", hidden: true);
        },
        maxPasswordAttempts: 3,
        maxKeyboardInteractiveAttempts: 3,
        onUserInfoRequest: (request) => _userInfo(request, gen),
        onUserauthBanner: (banner) {
          if (gen == _generation) terminal.write(banner.replaceAll('\r\n', '\n').replaceAll('\n', '\r\n'));
        },
        keepAliveInterval: const Duration(seconds: 15),
      );
      _client = client;
      await client.authenticated;
      if (gen != _generation) {
        client.close();
        return null;
      }
      return client;
    } catch (e) {
      if (gen != _generation) return null;
      _generation++;
      // 拒绝主机密钥后 dartssh2 报的是认证中止，这里按 OpenSSH 的说法提示
      _println(hostKeyRejected ? 'Host key verification failed.' : _describeError(e, target));
      _teardown();
      _setPhase(SshShellPhase.local);
      _newPrompt();
      return null;
    }
  }

  Future<List<SSHKeyPair>> _identities(SshTarget target, int gen) async {
    // 钥匙串读不出时只提示，仍可用密码登录
    var all = const <SshKey>[];
    try {
      all = await keys.load();
    } on SshKeyStoreException catch (e) {
      _println(_dim(l10n.sshKeyStoreUnavailable('${e.cause}')));
    }
    final chosen = <SshKey>[];
    final name = target.identity;
    if (name != null) {
      final key = keys.byName(name);
      if (key == null) {
        _println(l10n.sshKeyNotFound(name));
      } else {
        chosen.add(key);
      }
    } else {
      chosen.addAll(all);
    }
    final result = <SSHKeyPair>[];
    for (final key in chosen) {
      String? passphrase;
      if (key.encrypted) {
        passphrase = await _ask(l10n.sshPassphrasePrompt(key.name), hidden: true);
        if (gen != _generation) return const [];
        if (passphrase == null || passphrase.isEmpty) continue;
      }
      try {
        result.addAll(await SshKeyStore.decode(key.pem, passphrase));
      } catch (_) {
        _println(l10n.sshKeyLoadFailed(key.name));
      }
      if (gen != _generation) return const [];
    }
    return result;
  }

  Future<List<String>?> _userInfo(SSHUserInfoRequest request, int gen) async {
    if (gen != _generation) return null;
    if (request.name.trim().isNotEmpty) _println(request.name.trim());
    if (request.instruction.trim().isNotEmpty) _println(request.instruction.trim());
    final answers = <String>[];
    for (final prompt in request.prompts) {
      final text = prompt.promptText.isEmpty ? 'Password: ' : prompt.promptText;
      final answer = await _ask(text, hidden: !prompt.echo);
      if (answer == null || gen != _generation) return null;
      answers.add(answer);
    }
    return answers;
  }

  Future<bool> _verifyHostKey(SshTarget target, Uint8List fingerprintBytes, Uint8List hostKey, int gen) async {
    if (gen != _generation) return false;
    final fingerprint = utf8.decode(fingerprintBytes, allowMalformed: true);
    final type = sshKeyTypeLabel(SSHHostKey.getType(hostKey));
    final hostName = target.port == 22 ? target.host : '[${target.host}]:${target.port}';
    switch (knownHosts.verify(target.host, hostKey, target.port)) {
      case SSHKnownHostStatus.known:
        return true;
      case SSHKnownHostStatus.revoked:
        _println('\x1b[31m${l10n.sshHostKeyRevoked(type, hostName)}\x1b[0m');
        return false;
      case SSHKnownHostStatus.changed:
        const bar = '@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@';
        _println('\x1b[31m$bar');
        _println('@    WARNING: REMOTE HOST IDENTIFICATION HAS CHANGED!     @');
        _println('$bar\x1b[0m');
        _println(l10n.sshHostKeyChanged(type, fingerprint));
        _println(l10n.sshHostKeyChangedFix(hostName));
        return false;
      case SSHKnownHostStatus.unknown:
        _println(l10n.sshHostUnknown(hostName));
        _println(l10n.sshHostFingerprint(type, fingerprint));
        var question = l10n.sshHostConfirm;
        while (true) {
          final answer = await _ask(question);
          if (answer == null || gen != _generation) return false;
          final a = answer.trim();
          if (a.toLowerCase() == 'yes' || a.toLowerCase() == 'y' || a == fingerprint) {
            await knownHosts.add(target.host, target.port, hostKey);
            _println(l10n.sshHostAdded(hostName, type));
            return true;
          }
          if (a.toLowerCase() == 'no' || a.toLowerCase() == 'n') return false;
          question = l10n.sshHostConfirmAgain;
        }
    }
  }

  String _describeError(Object e, SshTarget target) {
    final where = 'ssh: connect to host ${target.host} port ${target.port}';
    return switch (e) {
      SocketException(:final osError, :final message) =>
        '$where: ${(osError?.message.isNotEmpty ?? false) ? osError!.message : message}',
      TimeoutException() => '$where: Connection timed out',
      SSHSocketError(:final error) => '$where: $error',
      SSHAuthError() => '${target.user}@${target.host}: Permission denied.\r\n${_dim(l10n.sshAuthFailedHint)}',
      SSHHostkeyError() => 'Host key verification failed.',
      SSHHandshakeError(:final message) => 'ssh: $message',
      SSHDisconnectError(:final message) => 'ssh: disconnected: $message',
      _ => 'ssh: $e',
    };
  }

  /// ssh-copy-id：把 App 里的公钥追加到服务器的 ~/.ssh/authorized_keys（已有的不重复添加）
  Future<void> _copyId(SshTarget target) async {
    final all = await keys.load();
    final name = target.identity;
    final chosen = name == null ? all : [?keys.byName(name)];
    if (chosen.isEmpty) {
      _println(name == null ? l10n.sshCopyIdNoKeys : l10n.sshKeyNotFound(name));
      _newPrompt();
      return;
    }
    final client = await _open(SshTarget(host: target.host, user: target.user, port: target.port));
    if (client == null) return;
    final gen = _generation;
    // 公钥行只含 base64、类型和密钥名，放进单引号是安全的；用 sh 执行，不受登录 shell 是 fish 之类的影响
    final quoted = chosen.map((k) => "'${k.publicKey}'").join(' ');
    final script = [
      'umask 077',
      r'mkdir -p "$HOME/.ssh" || exit 1',
      r'f="$HOME/.ssh/authorized_keys"',
      r'touch "$f" || exit 1',
      r'if [ -s "$f" ] && [ -n "$(tail -c 1 "$f")" ]; then echo >> "$f"; fi',
      'n=0',
      'for k in $quoted; do',
      r'  grep -qxF "$k" "$f" || { printf "%s\n" "$k" >> "$f" && n=$((n+1)); }',
      'done',
      r'echo "$n"',
      '',
    ].join('\n');
    try {
      final session = await client.execute('sh -s');
      _session = session;
      final out = StringBuffer();
      final err = StringBuffer();
      const decoder = Utf8Decoder(allowMalformed: true);
      final stdoutDone = session.stdout.cast<List<int>>().transform(decoder).forEach(out.write);
      final stderrDone = session.stderr.cast<List<int>>().transform(decoder).forEach(err.write);
      session.stdin.add(utf8.encode(script));
      await session.stdin.close();
      await session.done.timeout(const Duration(seconds: 30));
      await Future.wait([stdoutDone, stderrDone]).timeout(const Duration(seconds: 5), onTimeout: () => const []);
      if (gen != _generation) return;
      final added = int.tryParse(out.toString().trim().split('\n').last.trim());
      if (session.exitCode == 0 && added != null) {
        _println(added == 0 ? l10n.sshCopyIdAlready : l10n.sshCopyIdAdded(added));
        _println(_dim(l10n.sshCopyIdNext(target.sshArgs)));
      } else {
        final message = err.toString().trim();
        _println(l10n.sshCopyIdFailed(message.isEmpty ? 'exit ${session.exitCode}' : message));
      }
    } catch (e) {
      if (gen != _generation) return;
      _println(l10n.sshCopyIdFailed(e.toString()));
    }
    if (gen != _generation) return;
    _generation++;
    _teardown();
    _setPhase(SshShellPhase.local);
    _newPrompt();
  }

  void _onResize(int cols, int rows) {
    if (_phase == SshShellPhase.connected) _session?.resizeTerminal(cols, rows);
  }

  void _onTitle(String title) {
    if (_phase != SshShellPhase.connected) return;
    final next = title.trim().isEmpty ? null : title.trim();
    if (next == _title) return;
    _title = next;
    if (!_disposed) notifyListeners();
  }

  /// 远端结束后的数据可能比 done 晚一点到，稍等再收尾
  void _closedSoon(int gen, {Object? error}) {
    if (gen != _generation) return;
    Timer(const Duration(milliseconds: 60), () => _closed(gen, error: error));
  }

  void _closed(int gen, {Object? error}) {
    if (gen != _generation || _disposed) return;
    _generation++;
    final host = _target?.host ?? '';
    _teardown();
    _resetModes();
    if (terminal.buffer.cursorX != 0) terminal.write('\r\n');
    _println(_dim(error == null ? l10n.sshConnectionClosed(host) : l10n.sshConnectionLost(host, '$error')));
    _setPhase(SshShellPhase.local);
    _newPrompt();
  }

  /// 远端程序退出时可能没恢复的终端模式：备用屏幕、应用光标键、鼠标、括号粘贴、滚动区域
  void _resetModes() {
    final out = StringBuffer('\x1b[0m');
    if (terminal.isUsingAltBuffer) out.write('\x1b[?1049l');
    out.write('\x1b[?1l\x1b[?25h\x1b[?7h\x1b[?6l\x1b[r');
    out.write('\x1b[?1000l\x1b[?1002l\x1b[?1003l\x1b[?1006l\x1b[?1004l\x1b[?2004l\x1b[?2026l');
    terminal.write(out.toString());
  }

  void _cancelConnect({bool echo = true}) {
    if (_phase == SshShellPhase.local) return;
    _generation++;
    _teardown();
    if (echo) terminal.write('^C\r\n');
    _setPhase(SshShellPhase.local);
    _newPrompt();
  }

  void _teardown() {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    _subscriptions.clear();
    final pending = _pending;
    _pending = null;
    pending?.complete(null);
    _session?.close();
    _session = null;
    _client?.close();
    _client = null;
    _socket?.destroy();
    _socket = null;
    _title = null;
    _tmuxBlocked = false;
  }

  // MARK: - 输出

  Future<String?> _ask(String prompt, {bool hidden = false}) {
    _pending?.complete(null);
    final pending = _PendingPrompt(hidden: hidden, write: terminal.write, charWidth: unicodeV11.wcwidth);
    _pending = pending;
    if (terminal.buffer.cursorX != 0) terminal.write('\r\n');
    terminal.write(prompt);
    onFocusKeyboard?.call();
    return pending.future.whenComplete(() {
      if (identical(_pending, pending)) _pending = null;
    });
  }

  void _newPrompt([String text = '']) {
    if (_disposed) return;
    if (terminal.buffer.cursorX != 0) terminal.write('\r\n');
    _editor.start(_prompt, text: text);
  }

  void _println(String text) => terminal.write('${text.replaceAll('\r\n', '\n').replaceAll('\n', '\r\n')}\r\n');

  static String _dim(String text) => '\x1b[90m$text\x1b[0m';

  void _setPhase(SshShellPhase phase) {
    if (_phase == phase) return;
    _phase = phase;
    if (phase == SshShellPhase.local) _title = null;
    if (!_disposed) notifyListeners();
  }
}

/// 登录过程中的一行输入：密码（不回显）、主机确认、键盘交互
class _PendingPrompt {
  _PendingPrompt({required this.hidden, required this.write, required this.charWidth});

  final bool hidden;
  final void Function(String data) write;
  final int Function(int rune) charWidth;
  final _completer = Completer<String?>();
  final List<int> _runes = [];

  Future<String?> get future => _completer.future;

  void complete(String? value) {
    if (!_completer.isCompleted) _completer.complete(value);
  }

  void insert(String text) {
    for (final rune in text.runes) {
      if (rune < 0x20 || rune == 0x7f) continue;
      _runes.add(rune);
      if (!hidden) write(String.fromCharCode(rune));
    }
  }

  void control(int c) {
    switch (c) {
      case 0x0d || 0x0a:
        write('\r\n');
        complete(String.fromCharCodes(_runes));
      case 0x7f || 0x08:
        if (_runes.isEmpty) return;
        _erase(_runes.removeLast());
      case 0x15:
        while (_runes.isNotEmpty) {
          _erase(_runes.removeLast());
        }
    }
  }

  void _erase(int rune) {
    if (hidden) return;
    final width = charWidth(rune).clamp(0, 2);
    if (width == 0) return;
    write('${'\b' * width}${' ' * width}${'\b' * width}');
  }
}
