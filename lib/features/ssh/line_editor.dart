import 'dart:math' as math;

/// 本地终端的单行编辑器：插入、删除、左右移动、整行替换（历史记录），支持超过一行宽度时折行显示。
///
/// 每次修改都从提示符开头整行重画：回到提示符所在行，清掉以下内容，写出提示符和文字，再把光标移到对应位置。
class LineEditor {
  LineEditor({required this.write, required this.columns, required this.charWidth});

  /// 写到终端
  final void Function(String data) write;

  /// 终端当前列数
  final int Function() columns;

  /// 字符占几列（中文 2 列，组合字符 0 列）
  final int Function(int rune) charWidth;

  String _prompt = '';
  int _promptWidth = 0;
  final List<int> _runes = [];
  int _cursor = 0;

  /// 上次绘制后，光标在提示符所在行下面第几行
  int _cursorRow = 0;

  String get text => String.fromCharCodes(_runes);
  int get cursor => _cursor;
  bool get isEmpty => _runes.isEmpty;

  /// 在当前行（光标应在行首）开始新的一行输入
  void start(String prompt, {String text = '', int? promptWidth}) {
    _prompt = prompt;
    _promptWidth = promptWidth ?? _width(prompt.replaceAll(RegExp(r'\x1b\[[0-9;]*m'), '').runes);
    _runes
      ..clear()
      ..addAll(text.runes);
    _cursor = _runes.length;
    _cursorRow = 0;
    _refresh();
  }

  void insert(String text) {
    final runes = text.runes.where((r) => r >= 0x20 && r != 0x7f && (r < 0x80 || r > 0x9f)).toList();
    if (runes.isEmpty) return;
    _runes.insertAll(_cursor, runes);
    _cursor += runes.length;
    _refresh();
  }

  void backspace() {
    if (_cursor == 0) return;
    _runes.removeAt(--_cursor);
    _refresh();
  }

  void deleteForward() {
    if (_cursor >= _runes.length) return;
    _runes.removeAt(_cursor);
    _refresh();
  }

  void left() => _moveTo(_cursor - 1);
  void right() => _moveTo(_cursor + 1);
  void home() => _moveTo(0);
  void end() => _moveTo(_runes.length);

  /// 光标前移一个单词（Ctrl+←、Alt+B）
  void wordLeft() {
    var i = _cursor;
    while (i > 0 && _runes[i - 1] == 0x20) {
      i--;
    }
    while (i > 0 && _runes[i - 1] != 0x20) {
      i--;
    }
    _moveTo(i);
  }

  /// 光标后移一个单词（Ctrl+→、Alt+F）
  void wordRight() {
    var i = _cursor;
    while (i < _runes.length && _runes[i] == 0x20) {
      i++;
    }
    while (i < _runes.length && _runes[i] != 0x20) {
      i++;
    }
    _moveTo(i);
  }

  /// Ctrl+W：删除光标前的一个单词
  void deleteWord() {
    if (_cursor == 0) return;
    var i = _cursor;
    while (i > 0 && _runes[i - 1] == 0x20) {
      i--;
    }
    while (i > 0 && _runes[i - 1] != 0x20) {
      i--;
    }
    _runes.removeRange(i, _cursor);
    _cursor = i;
    _refresh();
  }

  /// Ctrl+U：删除光标前的内容
  void killToStart() {
    if (_cursor == 0) return;
    _runes.removeRange(0, _cursor);
    _cursor = 0;
    _refresh();
  }

  /// Ctrl+K：删除光标后的内容
  void killToEnd() {
    if (_cursor >= _runes.length) return;
    _runes.removeRange(_cursor, _runes.length);
    _refresh();
  }

  /// 整行替换（历史记录上下翻）
  void replace(String text) {
    _runes
      ..clear()
      ..addAll(text.runes);
    _cursor = _runes.length;
    _refresh();
  }

  /// Ctrl+L：清屏后重画当前行
  void clearScreen() {
    write('\x1b[H\x1b[2J\x1b[3J');
    _cursorRow = 0;
    _refresh();
  }

  /// 回车：光标移到末尾并换行，返回输入的内容
  String finish() {
    _cursor = _runes.length;
    final wrapped = _refresh();
    if (!wrapped) write('\r\n');
    _cursorRow = 0;
    return text;
  }

  /// Ctrl+C：保留已输入的内容，显示 ^C 并换行
  void cancel() {
    _cursor = _runes.length;
    _refresh();
    write('^C\r\n');
    _runes.clear();
    _cursor = 0;
    _cursorRow = 0;
  }

  void _moveTo(int position) {
    final p = position.clamp(0, _runes.length);
    if (p == _cursor) return;
    _cursor = p;
    _refresh();
  }

  int _width(Iterable<int> runes) {
    var total = 0;
    for (final r in runes) {
      total += math.max(0, charWidth(r));
    }
    return total;
  }

  /// 重画整行；返回末尾是否正好填满一行（已换到下一行开头）
  bool _refresh() {
    final cols = math.max(1, columns());
    final out = StringBuffer();
    if (_cursorRow > 0) out.write('\x1b[${_cursorRow}A');
    out
      ..write('\r\x1b[J')
      ..write(_prompt)
      ..write(String.fromCharCodes(_runes));
    final total = _promptWidth + _width(_runes);
    // 正好写满一行时终端停在行尾等待折行，换到下一行开头好统一计算
    final wrapped = total > 0 && total % cols == 0;
    if (wrapped) out.write('\r\n');
    final endRow = total ~/ cols;
    final target = _promptWidth + _width(_runes.take(_cursor));
    final targetRow = target ~/ cols;
    final targetCol = target % cols;
    if (endRow > targetRow) out.write('\x1b[${endRow - targetRow}A');
    out.write('\r');
    if (targetCol > 0) out.write('\x1b[${targetCol}C');
    _cursorRow = targetRow;
    write(out.toString());
    return wrapped && _cursor == _runes.length;
  }
}
