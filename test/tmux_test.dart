import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:komari/features/tmux/tmux_controller.dart';
import 'package:komari/features/tmux/tmux_host.dart';
import 'package:komari/features/tmux/tmux_model.dart';
import 'package:komari/features/tmux/tmux_panel_page.dart';
import 'package:komari/features/tmux/tmux_strip.dart';
import 'package:komari/l10n/l10n.dart';
import 'package:prism_ui/prism_ui.dart';
import 'package:xterm/xterm.dart';

// 取自 tmux 3.2a 的真实输出：两个会话，main 有两个窗口，0 号窗口分成三个窗格
const _sessions =
    'S\t\$1\t0\t1798545194\t1798545194\tbuild\n'
    'S\t\$0\t1\t1798545194\t1798545196\tmain\n';
const _windows =
    'W\t\$1\t@2\t0\t1\t0\t80\t24\t0\t0\tbash\n'
    'W\t\$0\t@0\t0\t1\t0\t100\t30\t0\t0\tvim\n'
    'W\t\$0\t@1\t1\t0\t0\t100\t30\t1\t0\t日志 窗口\n';
const _panes =
    'P\t@2\t%2\t0\t1\t0\t0\t80\t24\t0\t0\tbash\t/root\tshinori\n'
    'P\t@0\t%0\t0\t0\t0\t0\t50\t15\t0\t0\tvim\t/srv/app\tshinori\n'
    'P\t@0\t%6\t1\t1\t0\t16\t50\t14\t0\t0\tbash\t/srv/app/logs\tshinori\n'
    'P\t@0\t%5\t2\t0\t51\t0\t49\t30\t0\t1\thtop\t/root\tshinori\n'
    'P\t@1\t%1\t0\t1\t0\t0\t100\t30\t0\t0\ttail\t/var/log\tshinori\n';
const _client = 'C\t/dev/pts/18\t836636\t\$0\n';

TmuxResult _result({
  bool attached = true,
  String mouse = 'off',
  String? tty = '/dev/pts/18',
  String? foreground,
  int? foregroundPid,
}) => TmuxResult(
  code: 0,
  out: '$_sessions$_windows$_panes${attached ? _client : ''}$mouse\n',
  err: '',
  tty: tty,
  foreground: foreground ?? (attached ? 'tmux: client' : 'bash'),
  foregroundPid: foregroundPid,
);

class _FakeHost extends ChangeNotifier implements TmuxHost {
  TmuxLink link = TmuxLink.ready;
  bool attached = true;
  String? foreground;
  final calls = <List<String>>[];
  final typed = <String>[];

  /// 非空时，除查询以外的命令都以这个错误失败
  String? failWith;

  @override
  final Terminal terminal = Terminal();

  @override
  TmuxLink get tmuxLink => link;

  @override
  Object? tmuxContext;

  List<List<String>> get actions => calls.where((c) => c.first != '-u').toList();

  @override
  Future<TmuxResult> runTmux(List<String> args) async {
    if (link != TmuxLink.ready) throw const TmuxUnavailableException();
    calls.add(args);
    if (args.first == '-u') return _result(attached: attached, foreground: foreground);
    final error = failWith;
    if (error != null) return TmuxResult(code: 1, out: '', err: error);
    return TmuxResult(code: 0, out: args.first == 'new-session' ? '\$7\n' : '', err: '');
  }

  @override
  void runSnippet(String command) => typed.add(command);

  void setLink(TmuxLink value) {
    link = value;
    notifyListeners();
  }
}

Future<void> _pump(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 2.75;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    PrismApp(
      navigatorKey: rootNavigatorKey,
      locale: const Locale('en'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        AppUiLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      builder: (context, child) => ViewScope(size: MediaQuery.sizeOf(context), isMobile: true, child: child!),
      onGenerateRoute: (settings) => HomeRoute(settings: settings, builder: (_) => child),
    ),
  );
  await tester.pumpAndSettle();
}

/// 收掉控制器的定时器，免得测试结束时还有挂着的
Future<void> _finish(WidgetTester tester, TmuxController controller) async {
  await tester.pumpWidget(const SizedBox.shrink());
  controller.dispose();
  await tester.pump(const Duration(seconds: 3));
}

void main() {
  group('TmuxSnapshot.parse', () {
    test('attached terminal: sessions, windows, panes and the client that is this terminal', () {
      final snapshot = TmuxSnapshot.parse(_result());
      expect(snapshot.state, TmuxServerState.running);
      expect(snapshot.sessions.map((s) => s.name), ['build', 'main']);
      expect(snapshot.attached, isTrue);
      expect(snapshot.current?.name, 'main');
      expect(snapshot.current?.attached, 1);
      expect(snapshot.current?.windows.map((w) => '${w.index}:${w.name}'), ['0:vim', '1:日志 窗口']);
      final window = snapshot.currentWindow!;
      expect(window.id, '@0');
      expect((window.width, window.height), (100, 30));
      expect(window.panes.map((p) => p.id), ['%0', '%6', '%5']);
      expect(snapshot.currentPane?.id, '%6');
      expect(snapshot.currentPane?.folder, 'logs');
      expect(window.panes.last.inMode, isTrue);
      expect(snapshot.current!.windows.last.bell, isTrue);
      expect(snapshot.mouse, isFalse);
      expect(snapshot.atShell(altBuffer: true), isFalse);
    });

    test('not attached: sessions are listed and none is current', () {
      final snapshot = TmuxSnapshot.parse(_result(attached: false, mouse: 'on'));
      expect(snapshot.attached, isFalse);
      expect(snapshot.current, isNull);
      expect(snapshot.sessions, hasLength(2));
      expect(snapshot.mouse, isTrue);
      expect(snapshot.atShell(altBuffer: false), isTrue);
    });

    test('a client on another terminal is not this terminal', () {
      final snapshot = TmuxSnapshot.parse(_result(tty: '/dev/pts/3', foreground: 'bash'));
      expect(snapshot.attached, isFalse);
      expect(snapshot.sessions.last.attached, 1);
    });

    test('without a PTY name the client is matched by the foreground pid', () {
      expect(TmuxSnapshot.parse(_result(tty: null, foregroundPid: 836636)).current?.name, 'main');
      expect(TmuxSnapshot.parse(_result(tty: null, foregroundPid: 42)).attached, isFalse);
    });

    test('with no context at all, a full-screen terminal and a single client mean attached', () {
      const blind = TmuxResult(code: 0, out: '$_sessions$_windows$_panes${_client}off\n', err: '');
      expect(TmuxSnapshot.parse(blind, altBuffer: true).attached, isTrue);
      expect(TmuxSnapshot.parse(blind).attached, isFalse);
    });

    test('tmux missing', () {
      for (final result in const [
        TmuxResult(code: 127, out: '', err: 'sh: 1: exec: tmux: not found'),
        TmuxResult(code: -1, out: '', err: 'tmux: not found'),
      ]) {
        expect(TmuxSnapshot.parse(result).state, TmuxServerState.notInstalled);
      }
    });

    test('no server or no sessions', () {
      for (final err in const [
        'no server running on /tmp/tmux-0/default',
        'error connecting to /tmp/tmux-0/default (No such file or directory)',
      ]) {
        final snapshot = TmuxSnapshot.parse(TmuxResult(code: 1, out: '', err: err));
        expect(snapshot.state, TmuxServerState.noSessions);
        expect(snapshot.sessions, isEmpty);
      }
    });

    test('anything else is an error', () {
      expect(
        () => TmuxSnapshot.parse(const TmuxResult(code: -1, out: '', err: 'tmux timed out')),
        throwsA(isA<TmuxQueryException>()),
      );
    });

    test('numeric session names sort by value', () {
      const out =
          'S\t\$0\t0\t1\t1\t10\nS\t\$1\t0\t1\t1\t2\nS\t\$2\t0\t1\t1\talpha\n'
          'W\t\$0\t@0\t0\t1\t0\t80\t24\t0\t0\tsh\nW\t\$1\t@1\t0\t1\t0\t80\t24\t0\t0\tsh\n'
          'W\t\$2\t@2\t0\t1\t0\t80\t24\t0\t0\tsh\n';
      final snapshot = TmuxSnapshot.parse(const TmuxResult(code: 0, out: out, err: ''));
      expect(snapshot.sessions.map((s) => s.name), ['2', '10', 'alpha']);
    });
  });

  group('ssh channel', () {
    test('context line is split from the tmux output', () {
      expect(splitSshTmuxOutput('\x01/dev/pts/4\ttmux: client\nS\tx\n'), ('/dev/pts/4', 'tmux: client', 'S\tx\n'));
      expect(splitSshTmuxOutput('\x01\t\nrest'), (null, null, 'rest'));
      expect(splitSshTmuxOutput('plain'), (null, null, 'plain'));
    });

    test('arguments survive the shell', () {
      expect(shellQuote("it's"), r"'it'\''s'");
      expect(sshTmuxScript(['rename-window', '-t', '@1', r'a b; $(reboot) `x`']), contains(r"'a b; $(reboot) `x`'"));
    });

    test('the script runs under sh against a real tmux server', () async {
      final socket = 'komari-app-test-$pid';
      Future<ProcessResult> tmux(List<String> args) => Process.run('tmux', ['-L', socket, '-f', '/dev/null', ...args]);
      Future<TmuxResult> viaScript(List<String> args) async {
        final process = await Process.start('sh', ['-s']);
        process.stdin.write(sshTmuxScript(['-L', socket, ...args]));
        await process.stdin.close();
        final out = await process.stdout.transform(const SystemEncoding().decoder).join();
        final err = await process.stderr.transform(const SystemEncoding().decoder).join();
        final (tty, foreground, rest) = splitSshTmuxOutput(out);
        return TmuxResult(code: await process.exitCode, out: rest, err: err.trim(), tty: tty, foreground: foreground);
      }

      try {
        expect(TmuxSnapshot.parse(await viaScript(TmuxSnapshot.queryArgs)).state, TmuxServerState.noSessions);
        await tmux(['new-session', '-d', '-s', 'main', '-x', '120', '-y', '40']);
        await tmux(['split-window', '-h', '-t', 'main']);
        await tmux(['new-window', '-t', 'main:', '-n', '日志 窗口']);
        final renamed = await viaScript(['rename-session', '-t', 'main', "it's; \$(x)"]);
        expect(renamed.ok, isTrue, reason: renamed.err);

        final snapshot = TmuxSnapshot.parse(await viaScript(TmuxSnapshot.queryArgs));
        expect(snapshot.state, TmuxServerState.running);
        expect(snapshot.attached, isFalse);
        final session = snapshot.sessions.single;
        expect(session.name, "it's; \$(x)");
        expect(session.windows.map((w) => w.name).last, '日志 窗口');
        expect(session.windows.first.panes, hasLength(2));
        expect(snapshot.mouse, isFalse);
        // 用界面真正输入到 Shell 里的写法接入不了带特殊字符的名字，所以改用会话 id
        expect(TmuxController.typedTarget(session), "'${session.id}'");
      } finally {
        await tmux(['kill-server']);
      }
    }, skip: !Platform.isLinux || Process.runSync('sh', ['-c', 'command -v tmux']).exitCode != 0);
  });

  group('TmuxController', () {
    late _FakeHost host;
    late TmuxController controller;

    setUp(() {
      host = _FakeHost();
      controller = TmuxController(host);
    });

    tearDown(() => controller.dispose());

    test('loads on start and clears when the connection drops', () async {
      await controller.refresh();
      expect(controller.snapshot?.current?.name, 'main');
      host.setLink(TmuxLink.offline);
      expect(controller.snapshot, isNull);
      expect(controller.link, TmuxLink.offline);
    });

    test('attached: everything goes out of band, addressed by id', () async {
      await controller.refresh();
      final snapshot = controller.snapshot!;
      final build = snapshot.sessions.first;
      final main = snapshot.current!;
      final pane = snapshot.currentPane!;

      await controller.openSession(build);
      await controller.selectWindow(main, main.windows.last);
      await controller.newWindow(main);
      await controller.splitPane(pane, sideBySide: true);
      await controller.zoomPane(pane);
      await controller.renameWindow(main.windows.first, '-x y');
      await controller.newSession('scratch');
      await controller.detach();

      expect(host.typed, isEmpty);
      expect(host.actions, [
        ['switch-client', '-c', '/dev/pts/18', '-t', r'$1'],
        ['select-window', '-t', '@1', ';', 'switch-client', '-c', '/dev/pts/18', '-t', r'$0'],
        ['new-window', '-t', r'$0:', '-c', '#{pane_current_path}'],
        ['split-window', '-h', '-t', '%6', '-c', '#{pane_current_path}'],
        ['resize-pane', '-Z', '-t', '%6'],
        ['rename-window', '-t', '@0', '-x y'],
        ['new-session', '-d', '-P', '-F', '#{session_id}', '-s', 'scratch'],
        ['switch-client', '-c', '/dev/pts/18', '-t', r'$7'],
        ['detach-client', '-t', '/dev/pts/18'],
      ]);
    });

    test('not attached: attaching types into the shell', () async {
      host.attached = false;
      await controller.refresh();
      final build = controller.snapshot!.sessions.first;
      final main = controller.snapshot!.sessions.last;

      await controller.openSession(build);
      await controller.selectWindow(main, main.windows.last);
      await controller.newSession('scratch');
      await controller.newSession('main');

      expect(host.typed, [
        'tmux attach -t build',
        'tmux attach -t main',
        'tmux new-session -A -s scratch',
        'tmux attach -t main',
      ]);
      expect(host.actions, [
        ['select-window', '-t', '@1'],
      ]);
    });

    test('not attached and a program in the foreground: nothing is typed', () async {
      host
        ..attached = false
        ..foreground = 'vim';
      await controller.refresh();
      await expectLater(
        controller.openSession(controller.snapshot!.sessions.first),
        throwsA(
          isA<TmuxActionException>()
              .having((e) => e.kind, 'kind', TmuxFailure.notAtShell)
              .having((e) => e.detail, 'detail', 'vim'),
        ),
      );
      expect(host.typed, isEmpty);
    });

    test('tmux errors and a dropped connection are reported', () async {
      await controller.refresh();
      final pane = controller.snapshot!.currentPane!;
      host.failWith = "can't find pane: %6";
      await expectLater(
        controller.killPane(pane),
        throwsA(isA<TmuxActionException>().having((e) => e.detail, 'detail', "can't find pane: %6")),
      );
      host.link = TmuxLink.offline;
      await expectLater(
        controller.killPane(pane),
        throwsA(isA<TmuxActionException>().having((e) => e.kind, 'kind', TmuxFailure.unavailable)),
      );
    });
  });

  group('widgets', () {
    testWidgets('strip: window tabs of the attached session', (tester) async {
      final host = _FakeHost();
      final controller = TmuxController(host);
      var opened = 0;
      await _pump(
        tester,
        Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [TmuxStrip(controller: controller, onOpenPanel: () => opened++)],
        ),
      );

      expect(find.text('main'), findsOneWidget);
      expect(find.text('vim'), findsOneWidget);
      expect(find.text('日志 窗口'), findsOneWidget);
      expect(find.text('▪3'), findsOneWidget);

      await tester.tap(find.text('日志 窗口'));
      await tester.pump();
      expect(host.actions.last, ['select-window', '-t', '@1', ';', 'switch-client', '-c', '/dev/pts/18', '-t', r'$0']);

      await tester.tap(find.bySemanticsLabel('New window'));
      await tester.pump();
      expect(host.actions.last.first, 'new-window');

      await tester.tap(find.text('main'));
      expect(opened, 1);

      // 当前窗口：点开是窗口 / 窗格操作
      await tester.tap(find.text('vim'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Split left / right'));
      await tester.pumpAndSettle();
      expect(host.actions.last, ['split-window', '-h', '-t', '%6', '-c', '#{pane_current_path}']);

      await _finish(tester, controller);
    });

    testWidgets('strip: sessions to attach, hidden once dismissed or when there are none', (tester) async {
      final host = _FakeHost()..attached = false;
      final controller = TmuxController(host);
      await _pump(
        tester,
        Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [TmuxStrip(controller: controller, onOpenPanel: () {})],
        ),
      );

      expect(find.text('build'), findsOneWidget);
      expect(find.text('main'), findsOneWidget);
      await tester.tap(find.text('build'));
      await tester.pump();
      expect(host.typed, ['tmux attach -t build']);

      await tester.tap(find.bySemanticsLabel('Hide'));
      await tester.pump();
      expect(find.text('build'), findsNothing);

      host.setLink(TmuxLink.offline);
      await tester.pump();
      expect(find.text('main'), findsNothing);

      await _finish(tester, controller);
    });

    testWidgets('panel: pane map, sessions and options', (tester) async {
      final host = _FakeHost();
      final controller = TmuxController(host);
      var prefix = 0x02;
      await _pump(tester, TmuxPanelPage(controller: controller, prefixByte: prefix, onPrefix: (byte) => prefix = byte));

      expect(find.textContaining('Current window'), findsOneWidget);
      expect(find.byType(TmuxPaneMap), findsOneWidget);
      expect(find.text('htop ↕'), findsOneWidget);
      expect(find.textContaining('main · Current session'), findsOneWidget);
      expect(find.text('build'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // 点窗格切换焦点
      await tester.tap(find.text('htop ↕'));
      await tester.pump();
      expect(host.actions.last, ['select-pane', '-t', '%5']);

      await tester.tap(find.text('Zoom'));
      await tester.pump();
      expect(host.actions.last, ['resize-pane', '-Z', '-t', '%6']);

      await tester.scrollUntilVisible(find.text('Touch'), 300, scrollable: find.byType(Scrollable).first);
      expect(find.text('Detach (keeps running)'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await _finish(tester, controller);
    });

    testWidgets('panel: nothing running, tmux missing, disconnected', (tester) async {
      final host = _NoTmuxHost();
      final controller = TmuxController(host);
      await _pump(tester, TmuxPanelPage(controller: controller, prefixByte: 0x02, onPrefix: (_) {}));
      expect(find.text('No sessions running'), findsOneWidget);
      expect(find.text('New session'), findsOneWidget);

      host.error = 'tmux: not found';
      await controller.refresh();
      await tester.pump();
      expect(find.text('tmux is not installed on the server'), findsOneWidget);

      host.setLink(TmuxLink.offline);
      await tester.pump();
      expect(find.text('Available once connected'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await _finish(tester, controller);
    });
  });
}

class _NoTmuxHost extends _FakeHost {
  String error = 'no server running on /tmp/tmux-0/default';

  @override
  Future<TmuxResult> runTmux(List<String> args) async {
    if (link != TmuxLink.ready) throw const TmuxUnavailableException();
    return TmuxResult(code: error.contains('not found') ? -1 : 1, out: '', err: error);
  }
}
