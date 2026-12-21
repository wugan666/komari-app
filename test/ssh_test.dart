import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:komari/features/ssh/line_editor.dart';
import 'package:komari/features/ssh/ssh_command.dart';
import 'package:komari/features/ssh/ssh_store.dart';
import 'package:xterm/xterm.dart';

/// 内存里的钥匙串；failReads 模拟钥匙串被锁或读失败
class _FakeStorage extends FlutterSecureStorage {
  _FakeStorage(this.data);

  final Map<String, String> data;
  bool failReads = false;
  int writes = 0;

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (failReads) throw PlatformException(code: 'locked', message: 'keychain locked');
    return data[key];
  }

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    writes++;
    data[key] = value!;
  }
}

String _row(Terminal t, int y) {
  final line = t.buffer.lines[y];
  final out = StringBuffer();
  for (var x = 0; x < t.viewWidth; x++) {
    final c = line.getCodePoint(x);
    if (c != 0) out.writeCharCode(c);
  }
  return out.toString().trimRight();
}

void main() {
  group('splitCommandLine', () {
    test('quotes and escapes', () {
      expect(splitCommandLine('ssh  root@h  "echo a b"'), ['ssh', 'root@h', 'echo a b']);
      expect(splitCommandLine(r"a 'b c' d\ e"), ['a', 'b c', 'd e']);
      expect(splitCommandLine(''), isEmpty);
      expect(() => splitCommandLine('a "b'), throwsA(isA<SshUsageException>()));
    });
  });

  group('parseSshArgs', () {
    SshTarget p(String line) => parseSshArgs(splitCommandLine(line));

    test('destination forms', () {
      expect(p('root@1.2.3.4'), const SshTarget(host: '1.2.3.4'));
      expect(p('1.2.3.4'), const SshTarget(host: '1.2.3.4', user: 'root'));
      expect(p('admin@example.com'), const SshTarget(host: 'example.com', user: 'admin'));
      expect(p('ssh://u@h:2200'), const SshTarget(host: 'h', user: 'u', port: 2200));
      expect(p('u@h:2200'), const SshTarget(host: 'h', user: 'u', port: 2200));
      expect(p('u@[::1]:2200'), const SshTarget(host: '::1', user: 'u', port: 2200));
      expect(p('u@2001:db8::1'), const SshTarget(host: '2001:db8::1', user: 'u'));
    });

    test('options before and after the host', () {
      expect(p('-p 2222 root@h'), const SshTarget(host: 'h', port: 2222));
      expect(p('root@h -p 2222'), const SshTarget(host: 'h', port: 2222));
      expect(p('-p2222 -l admin h'), const SshTarget(host: 'h', user: 'admin', port: 2222));
      expect(
        p('-i mykey -o Port=2200 -o User=x h'),
        const SshTarget(host: 'h', user: 'x', port: 2200, identity: 'mykey'),
      );
      expect(p('-4 -C -v -o StrictHostKeyChecking=no root@h'), const SshTarget(host: 'h'));
    });

    test('remote command and tty', () {
      expect(p('root@h uptime -p'), const SshTarget(host: 'h', command: 'uptime -p'));
      expect(p('-tt root@h htop'), const SshTarget(host: 'h', command: 'htop', forceTty: true));
    });

    test('errors', () {
      expect(() => p(''), throwsA(isA<SshUsageException>()));
      expect(() => p('-p 70000 h'), throwsA(isA<SshUsageException>()));
      expect(() => p('-L 8080:localhost:80 h'), throwsA(isA<SshUsageException>()));
      expect(() => p('-Z h'), throwsA(isA<SshUsageException>()));
      expect(() => p('-p'), throwsA(isA<SshUsageException>()));
    });

    test('display', () {
      expect(p('root@h').display, 'root@h');
      expect(p('u@[::1]:2200').display, 'u@[::1]:2200');
    });
  });

  test('parseHostAndPort', () {
    expect(parseHostAndPort('h'), ('h', 22));
    expect(parseHostAndPort('h:2200'), ('h', 2200));
    expect(parseHostAndPort('[h]:2200'), ('h', 2200));
    expect(parseHostAndPort('2001:db8::1'), ('2001:db8::1', 22));
  });

  group('SshKeyStore', () {
    const saved = '{"old":{"pem":"PEM","pub":"ssh-ed25519 AAAA old"},"odd":{"x":1}}';

    test('a failed read never overwrites the saved keys', () async {
      final storage = _FakeStorage({'ssh.keys': saved})..failReads = true;
      final store = SshKeyStore(storage: storage);
      await expectLater(store.load(), throwsA(isA<SshKeyStoreException>()));
      expect(store.loadError, isA<PlatformException>());
      expect(store.keys, isEmpty);
      await expectLater(store.generate('new'), throwsA(isA<SshKeyStoreException>()));
      await expectLater(store.delete('old'), throwsA(isA<SshKeyStoreException>()));
      expect(storage.writes, 0);
      expect(storage.data['ssh.keys'], saved);

      // 读取恢复后不再用缓存的空列表：原有的私钥（包括读不懂的条目）都保留
      storage.failReads = false;
      expect((await store.load()).map((k) => k.name), ['old']);
      expect(store.loadError, isNull);
      await store.generate('new');
      final map = jsonDecode(storage.data['ssh.keys']!) as Map<String, dynamic>;
      expect(map.keys, containsAll(['old', 'odd', 'new']));
      expect(map['old'], {'pem': 'PEM', 'pub': 'ssh-ed25519 AAAA old'});
    });

    test('corrupt storage is reported, not replaced', () async {
      final storage = _FakeStorage({'ssh.keys': 'not json'});
      final store = SshKeyStore(storage: storage);
      await expectLater(store.load(), throwsA(isA<SshKeyStoreException>()));
      await expectLater(store.generate('new'), throwsA(isA<SshKeyStoreException>()));
      expect(storage.writes, 0);
      expect(storage.data['ssh.keys'], 'not json');
    });

    test('empty storage loads and saves', () async {
      final storage = _FakeStorage({});
      final store = SshKeyStore(storage: storage);
      expect(await store.load(), isEmpty);
      await store.generate('k1');
      await store.delete('k1');
      expect(jsonDecode(storage.data['ssh.keys']!), isEmpty);
      expect(storage.writes, 2);
    });
  });

  group('LineEditor', () {
    late Terminal terminal;
    late LineEditor editor;

    setUp(() {
      terminal = Terminal()..resize(12, 6);
      editor = LineEditor(write: terminal.write, columns: () => terminal.viewWidth, charWidth: unicodeV11.wcwidth);
      editor.start('> ');
    });

    test('edits in the middle of the line', () {
      editor.insert('ssh rot@h');
      editor
        ..left()
        ..left()
        ..left()
        ..left();
      editor.insert('o');
      expect(editor.text, 'ssh root@h');
      expect(_row(terminal, 0), '> ssh root@h');
      expect(terminal.buffer.cursorX, 8);
      editor.home();
      expect(terminal.buffer.cursorX, 2);
      editor.deleteWord();
      editor.end();
      editor.deleteWord();
      expect(editor.text, 'ssh ');
    });

    test('wraps long lines and redraws all rows', () {
      editor.insert('abcdefghijklmnopqrstu'); // 2 + 21 = 23 cells: two rows
      expect(_row(terminal, 0), '> abcdefghij');
      expect(_row(terminal, 1), 'klmnopqrstu');
      expect((terminal.buffer.cursorX, terminal.buffer.cursorY), (11, 1));
      editor.home();
      expect((terminal.buffer.cursorX, terminal.buffer.cursorY), (2, 0));
      editor.deleteForward();
      expect(_row(terminal, 0), '> bcdefghijk');
      expect(_row(terminal, 1), 'lmnopqrstu');
      editor.end();
      editor.insert('vw'); // exactly two full rows: cursor moves to the next row
      expect((terminal.buffer.cursorX, terminal.buffer.cursorY), (0, 2));
      editor.backspace();
      expect((terminal.buffer.cursorX, terminal.buffer.cursorY), (11, 1));
      expect(editor.finish(), 'bcdefghijklmnopqrstuv');
      expect((terminal.buffer.cursorX, terminal.buffer.cursorY), (0, 2));
    });

    test('wide characters', () {
      editor.insert('中文');
      expect(terminal.buffer.cursorX, 6);
      editor.left();
      expect(terminal.buffer.cursorX, 4);
    });

    test('history replace and cancel', () {
      editor.insert('abc');
      editor.replace('ssh root@1.2.3.4');
      expect(editor.text, 'ssh root@1.2.3.4');
      editor.cancel();
      expect(editor.text, '');
    });
  });
}
