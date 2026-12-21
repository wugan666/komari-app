import 'package:flutter_test/flutter_test.dart';
import 'package:xterm/xterm.dart';

/// The fixes in third_party/xterm (see KOMARI.md) that Codex, Claude Code and
/// tmux rely on.
void main() {
  Terminal terminal({void Function(String)? onOutput}) => Terminal(onOutput: onOutput)..resize(40, 10);

  String row(Terminal t, int y) => t.buffer.lines[t.buffer.scrollBack + y].getText().trimRight();

  test('CSI Ps H with one parameter moves to that row', () {
    final t = terminal()..write('\x1b[5Hhere');
    expect(row(t, 4), 'here');
    expect(row(t, 0), '');
  });

  test('an empty first parameter counts as row 1', () {
    final t = terminal()..write('\x1b[;5Hx');
    expect(t.buffer.cursorY, 0);
    expect(row(t, 0), 'x');
  });

  test('XTMODKEYS and kitty keyboard sequences leave the text alone', () {
    final t = terminal()..write('\x1b[>4;2m\x1b[>5u\x1b[<u\x1b[?uplain');
    expect(t.cursor.isUnderline, isFalse);
    expect(t.cursor.isFaint, isFalse);
    expect(row(t, 0), 'plain');
    expect(t.buffer.cursorX, 5);
  });

  test('DCS and APC strings are dropped, not printed', () {
    final t = terminal()..write('\x1bP+q544e\x1b\\\x1b_Gf=24;AAAA\x1b\\ok');
    expect(row(t, 0), 'ok');
  });

  test('a DCS split across writes is still dropped', () {
    final t = terminal()
      ..write('\x1bPtmux;\x1b\x1b]11;?')
      ..write('\x07\x1b\\ok');
    expect(row(t, 0), 'ok');
  });

  test('synchronized output holds repaints until the frame ends', () {
    final t = terminal();
    var repaints = 0;
    t.addListener(() => repaints++);
    t.write('\x1b[?2026h\x1b[2Jhalf');
    expect(repaints, 0);
    t.write(' frame\x1b[?2026l');
    expect(repaints, 1);
    expect(row(t, 0), 'half frame');
  });

  test('DECRQM reports synchronized output as supported', () {
    final replies = <String>[];
    final t = terminal(onOutput: replies.add)..write('\x1b[?2026\$p');
    expect(replies, ['\x1b[?2026;2\$y']);
    t.write('\x1b[?2026h\x1b[?2026\$p\x1b[?2026l');
    expect(replies.last, '\x1b[?2026;1\$y');
    t.write('\x1b[?9999\$p');
    expect(replies.last, '\x1b[?9999;0\$y');
  });

  test('CSI 1 K erases the cell under the cursor too', () {
    final t = terminal()..write('abcdef\x1b[1;3H\x1b[1K');
    final line = t.buffer.lines[t.buffer.scrollBack];
    expect(line.getCodePoint(2), 0);
    expect(line.getCodePoint(3), 'd'.codeUnitAt(0));
  });

  test('SGR colours without arguments, or in colon form, do not throw', () {
    final t = terminal()..write('\x1b[38m\x1b[48;5m\x1b[38:2::10:20:30m\x1b[4:3mX\x1b[4:0mY');
    expect(row(t, 0), 'XY');
    expect(t.cursor.isUnderline, isFalse);
  });

  test('leaving the alternate screen restores the cursor', () {
    final t = terminal()..write('\x1b[3;7H\x1b[?1049h\x1b[H\x1b[?1049l');
    expect(t.isUsingAltBuffer, isFalse);
    expect((t.buffer.cursorX, t.buffer.cursorY), (6, 2));
  });
}
