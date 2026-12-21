import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:komari/features/terminal/terminal_search.dart';
import 'package:xterm/xterm.dart';

Terminal _terminal(String text, {int width = 20}) => Terminal(maxLines: 100)
  ..resize(width, 5)
  ..write(text);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('finds each match, ignoring case unless asked', () {
    final terminal = _terminal('hello world\r\nsay HELLO\r\n');
    expect(findInBuffer(terminal.buffer, 'hello'), const [TerminalMatch(0, 0, 0, 5), TerminalMatch(1, 4, 1, 9)]);
    expect(findInBuffer(terminal.buffer, 'hello', caseSensitive: true), const [TerminalMatch(0, 0, 0, 5)]);
    expect(findInBuffer(terminal.buffer, ''), isEmpty);
    expect(findInBuffer(terminal.buffer, 'll', limit: 1), hasLength(1));
  });

  test('a wrapped line is searched and exported as one', () {
    final line = ['a' * 18, 'XYZb'].join();
    final terminal = _terminal(line);
    expect(findInBuffer(terminal.buffer, 'xyz'), const [TerminalMatch(0, 18, 1, 1)]);
    expect(terminalText(terminal.buffer), [line, ''].join('\n'));
  });

  test('wide characters keep their columns', () {
    final terminal = _terminal('中文abc 中');
    expect(findInBuffer(terminal.buffer, 'abc'), const [TerminalMatch(0, 4, 0, 7)]);
    expect(findInBuffer(terminal.buffer, '文a'), const [TerminalMatch(0, 2, 0, 5)]);
    expect(findInBuffer(terminal.buffer, '中'), hasLength(2));
    expect(terminalText(terminal.buffer), '中文abc 中\n');
  });

  test('export leaves out trailing blanks and blank lines', () {
    final terminal = _terminal('one  \r\n\r\ntwo\r\n\r\n');
    expect(terminalText(terminal.buffer), 'one\n\ntwo\n');
    expect(terminalText(_terminal('').buffer), '');
  });

  test('search steps, wraps, follows new output and clears its highlight', () {
    final terminal = _terminal('foo 1\r\nfoo 2\r\nfoo 3\r\n');
    final controller = TerminalController();
    final scroll = ScrollController();
    final search = TerminalSearch(terminal: terminal, controller: controller, scroll: scroll, lineHeight: () => null)
      ..open()
      ..query = 'FOO';
    // Enter before the typing settles finds at once, the newest first.
    search.previous();
    expect((search.count, search.position), (3, 3));
    expect(controller.highlights, hasLength(1));
    search.previous();
    expect(search.position, 2);
    search
      ..next()
      ..next();
    expect(search.position, 1);
    terminal.write('foo 4\r\n');
    search.previous();
    expect((search.count, search.position), (4, 4));
    search.caseSensitive = true;
    expect((search.count, search.position), (0, 0));
    expect(controller.highlights, isEmpty);
    search.caseSensitive = false;
    expect(controller.highlights, hasLength(1));
    search.close();
    expect(controller.highlights, isEmpty);
    expect(search.isOpen, isFalse);
    search.dispose();
    controller.dispose();
    scroll.dispose();
  });

  test('search shortcut', () {
    const event = KeyDownEvent(
      physicalKey: PhysicalKeyboardKey.keyF,
      logicalKey: LogicalKeyboardKey.keyF,
      timeStamp: Duration.zero,
    );
    // No modifier held: plain F goes to the shell.
    expect(isTerminalSearchShortcut(event), isFalse);
  });
}
