import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:xterm/xterm.dart';

import 'terminal_theme.dart';

/// 辅助键栏上的按键
enum TerminalBarKeyKind {
  esc,
  tab,
  backTab,
  ctrl,
  alt,
  left,
  up,
  down,
  right,
  home,
  end,
  pageUp,
  pageDown,
  newline,
  tmuxPrefix,
  text,
}

@immutable
class TerminalBarKey {
  const TerminalBarKey._(this.kind, [this.text = '']);

  const TerminalBarKey.text(String value) : this._(TerminalBarKeyKind.text, value);

  static const esc = TerminalBarKey._(TerminalBarKeyKind.esc);
  static const tab = TerminalBarKey._(TerminalBarKeyKind.tab);
  static const backTab = TerminalBarKey._(TerminalBarKeyKind.backTab);
  static const newline = TerminalBarKey._(TerminalBarKeyKind.newline);
  static const tmuxPrefix = TerminalBarKey._(TerminalBarKeyKind.tmuxPrefix);
  static const ctrl = TerminalBarKey._(TerminalBarKeyKind.ctrl);
  static const alt = TerminalBarKey._(TerminalBarKeyKind.alt);
  static const left = TerminalBarKey._(TerminalBarKeyKind.left);
  static const up = TerminalBarKey._(TerminalBarKeyKind.up);
  static const down = TerminalBarKey._(TerminalBarKeyKind.down);
  static const right = TerminalBarKey._(TerminalBarKeyKind.right);
  static const home = TerminalBarKey._(TerminalBarKeyKind.home);
  static const end = TerminalBarKey._(TerminalBarKeyKind.end);
  static const pageUp = TerminalBarKey._(TerminalBarKeyKind.pageUp);
  static const pageDown = TerminalBarKey._(TerminalBarKeyKind.pageDown);

  final TerminalBarKeyKind kind;
  final String text;
}

/// 键盘、辅助键栏和 tmux 菜单的输入处理，节点终端（Komari WebSocket）和 SSH 终端共用。
mixin TerminalInput on ChangeNotifier {
  Terminal get terminal;

  /// 把字节发给另一端的程序
  void sendInput(List<int> bytes);

  /// 粘滞键等状态变化时通知界面
  @protected
  void inputChanged() => notifyListeners();

  bool _ctrlLatched = false;
  bool _altLatched = false;

  bool get ctrlLatched => _ctrlLatched;
  bool get altLatched => _altLatched;

  /// tmux 前缀键（Ctrl+B 0x02 或 Ctrl+A 0x01），由页面按设置更新
  int tmuxPrefixByte = 0x02;

  /// 发 tmux 前缀键再发 [keys]，如 'c' 新建窗口
  void sendTmuxKeys(String keys) {
    _clearLatches();
    sendInput([tmuxPrefixByte, ...utf8.encode(keys)]);
  }

  /// 在 tmux 命令行（前缀 + :）里执行一条命令，如 `set -g mouse on`
  void runTmuxCommand(String command) => sendTmuxKeys(':$command\r');

  /// 运行命令片段：换行统一成回车，末尾自动补回车。
  void runSnippet(String command) {
    final trimmed = command.replaceAll(RegExp(r'^[\r\n]+|[\r\n]+$'), '');
    if (trimmed.isEmpty) return;
    final normalized = trimmed.replaceAll('\r\n', '\r').replaceAll('\n', '\r');
    sendInput(utf8.encode('$normalized\r'));
  }

  /// 粘贴：换行转成回车；远端开启 bracketed paste 时由 xterm 包上括号序列。
  void paste(String text) {
    if (text.isEmpty) return;
    terminal.paste(text.replaceAll('\r\n', '\r').replaceAll('\n', '\r'));
  }

  // MARK: - 键盘输入

  /// xterm 产生的输出：软键盘、硬件键盘、粘贴以及终端应答。
  void handleTerminalOutput(String data) {
    // 软键盘的回车键插入的是换行，终端需要回车（与 SwiftTerm 一致）
    userTyped(data == '\n' ? '\r' : data);
  }

  /// 用户输入（含辅助键栏的字符键），会套用粘滞的 Ctrl / Alt。
  void userTyped(String text) => sendInput(_applyLatchedModifiers(utf8.encode(text)));

  void press(TerminalBarKey key) {
    switch (key.kind) {
      case TerminalBarKeyKind.ctrl:
        _ctrlLatched = !_ctrlLatched;
        inputChanged();
      case TerminalBarKeyKind.alt:
        _altLatched = !_altLatched;
        inputChanged();
      case TerminalBarKeyKind.esc:
        userTyped('\x1b');
      case TerminalBarKeyKind.tab:
        userTyped('\t');
      case TerminalBarKeyKind.backTab:
        // Shift+Tab：Claude Code 切换模式、表单里往回跳
        _clearLatches();
        sendInput(utf8.encode('\x1b[Z'));
      case TerminalBarKeyKind.newline:
        // 换行（Ctrl+J）：Claude Code、Codex 的输入框里换行而不发送
        _clearLatches();
        sendInput(const [0x0a]);
      case TerminalBarKeyKind.tmuxPrefix:
        sendTmuxKeys('');
      case TerminalBarKeyKind.text:
        userTyped(key.text);
      case TerminalBarKeyKind.up:
        _sendCursor('A');
      case TerminalBarKeyKind.down:
        _sendCursor('B');
      case TerminalBarKeyKind.right:
        _sendCursor('C');
      case TerminalBarKeyKind.left:
        _sendCursor('D');
      case TerminalBarKeyKind.home:
        _sendCursor('H');
      case TerminalBarKeyKind.end:
        _sendCursor('F');
      case TerminalBarKeyKind.pageUp:
        _sendTildeKey(5);
      case TerminalBarKeyKind.pageDown:
        _sendTildeKey(6);
    }
  }

  /// xterm 修饰键参数：1 + Alt(2) + Ctrl(4)
  int get _modifierParameter => 1 + (_altLatched ? 2 : 0) + (_ctrlLatched ? 4 : 0);

  void _clearLatches() {
    if (!_ctrlLatched && !_altLatched) return;
    _ctrlLatched = false;
    _altLatched = false;
    inputChanged();
  }

  /// 方向键 / Home / End：带修饰键发 `CSI 1;<mod><final>`，否则按应用光标模式（DECCKM）发 SS3 或 CSI。
  void _sendCursor(String finalByte) {
    final modifier = _modifierParameter;
    if (modifier > 1) {
      _clearLatches();
      sendInput(utf8.encode('\x1b[1;$modifier$finalByte'));
    } else {
      sendInput(utf8.encode(terminal.cursorKeysMode ? '\x1bO$finalByte' : '\x1b[$finalByte'));
    }
  }

  void _sendTildeKey(int code) {
    final modifier = _modifierParameter;
    _clearLatches();
    sendInput(utf8.encode(modifier > 1 ? '\x1b[$code;$modifier~' : '\x1b[$code~'));
  }

  /// 粘滞 Ctrl / Alt 只作用于单个字符：Ctrl 转成控制字符，Alt 前置 ESC。
  List<int> _applyLatchedModifiers(List<int> bytes) {
    if (!_ctrlLatched && !_altLatched) return bytes;
    final text = utf8.decode(bytes, allowMalformed: true);
    if (text.runes.length != 1) return bytes;
    var output = bytes;
    if (_ctrlLatched && output.length == 1) {
      final mapped = controlByte(output[0]);
      if (mapped != null) output = [mapped];
    }
    if (_altLatched) output = [0x1b, ...output];
    _clearLatches();
    return output;
  }

  static int? controlByte(int byte) {
    if (byte >= 0x61 && byte <= 0x7a) return byte - 0x60; // a-z → ^A-^Z
    if (byte >= 0x40 && byte <= 0x5f) return byte - 0x40; // @ A-Z [ \ ] ^ _
    if (byte == 0x20 || byte == 0x32) return 0x00; // 空格、2 → NUL
    if (byte >= 0x33 && byte <= 0x37) return byte - 0x18; // 3-7 → ESC、FS、GS、RS、US
    if (byte == 0x2f) return 0x1f; // / → US
    if (byte == 0x3f || byte == 0x38) return 0x7f; // ?、8 → DEL
    return null;
  }

  /// 颜色查询（OSC 10/11/12/4）和 OSC 52 写剪贴板；处理了返回 true
  bool handleCommonOsc(String code, List<String> args) {
    switch (code) {
      // 颜色查询：Codex 等按终端前景 / 背景色挑配色，不回应就当成未知终端
      case '10' || '11' || '12':
        if (args.isEmpty || args.first != '?') return true;
        final theme = TerminalColors.xtermTheme;
        final color = switch (code) {
          '10' => theme.foreground,
          '11' => theme.background,
          _ => theme.cursor,
        };
        sendInput(utf8.encode('\x1b]$code;${_xcolor(color)}\x1b\\'));
        return true;
      case '4':
        // OSC 4 ; index ; ? [; index ; ? ...]
        final replies = StringBuffer();
        for (var i = 0; i + 1 < args.length; i += 2) {
          final index = int.tryParse(args[i]);
          if (index == null || index < 0 || index > 255 || args[i + 1] != '?') continue;
          replies.write('\x1b]4;$index;${_xcolor(_paletteColor(index))}\x1b\\');
        }
        if (replies.isNotEmpty) sendInput(utf8.encode(replies.toString()));
        return true;
      case '52':
        // OSC 52 写剪贴板：与网页端一致，允许远端写入，不允许读取
        if (args.length < 2) return true;
        final data = args.last;
        if (data.isEmpty || data == '?') return true;
        try {
          final text = utf8.decode(base64.decode(base64.normalize(data)), allowMalformed: true);
          if (text.isNotEmpty) unawaited(Clipboard.setData(ClipboardData(text: text)));
        } catch (_) {}
        return true;
    }
    return false;
  }

  /// xterm 的颜色格式 rgb:rrrr/gggg/bbbb
  static String _xcolor(Color color) {
    String channel(double value) => ((value * 255).round() * 257).toRadixString(16).padLeft(4, '0');
    return 'rgb:${channel(color.r)}/${channel(color.g)}/${channel(color.b)}';
  }

  /// 256 色调色板：前 16 色取主题，其余是 6×6×6 色立方和灰阶
  static Color _paletteColor(int index) {
    final t = TerminalColors.xtermTheme;
    if (index < 16) {
      return [
        t.black,
        t.red,
        t.green,
        t.yellow,
        t.blue,
        t.magenta,
        t.cyan,
        t.white,
        t.brightBlack,
        t.brightRed,
        t.brightGreen,
        t.brightYellow,
        t.brightBlue,
        t.brightMagenta,
        t.brightCyan,
        t.brightWhite,
      ][index];
    }
    if (index < 232) {
      final i = index - 16;
      int level(int v) => v == 0 ? 0 : 55 + v * 40;
      return Color.fromARGB(255, level(i ~/ 36), level(i ~/ 6 % 6), level(i % 6));
    }
    final gray = 8 + (index - 232) * 10;
    return Color.fromARGB(255, gray, gray, gray);
  }
}
