import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:komari/features/settings/settings_page.dart';
import 'package:komari/features/ssh/ssh_keys_page.dart';
import 'package:komari/features/ssh/ssh_terminal_page.dart';
import 'package:komari/l10n/l10n.dart';
import 'package:komari/models/instance.dart';
import 'package:komari/state/instances.dart';
import 'package:komari/state/providers.dart';
import 'package:komari/state/update_check.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:prism_ui/prism_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xterm/xterm.dart';

class _FakeInstances extends InstancesNotifier {
  @override
  InstancesState build() => const InstancesState(
    list: [Instance(id: 'lab', name: 'lab', baseUrl: 'http://127.0.0.1:9', authMode: AuthMode.password)],
    selectedId: 'lab',
  );
}

/// 页面冒烟测试：能打开、主要按钮有反应、不抛异常。不联网。
Future<SharedPreferences> _pump(WidgetTester tester, Widget page, {List overrides = const []}) async {
  SharedPreferences.setMockInitialValues({});
  FlutterSecureStorage.setMockInitialValues({});
  PackageInfo.setMockInitialValues(
    appName: 'Komari',
    packageName: 'com.wugan666.komari',
    version: '2.4.0',
    buildNumber: '27',
    buildSignature: '',
  );
  final shared = await SharedPreferences.getInstance();
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 2.75;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        prefsProvider.overrideWithValue(shared),
        instancesProvider.overrideWith(_FakeInstances.new),
        clientProvider.overrideWithValue(null),
        ...overrides.cast(),
      ],
      child: PrismApp(
        navigatorKey: rootNavigatorKey,
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          AppUiLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        builder: (context, child) => ViewScope(size: MediaQuery.sizeOf(context), isMobile: true, child: child!),
        onGenerateRoute: (settings) => HomeRoute(settings: settings, builder: (_) => page),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return shared;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  // 设置页是懒加载列表：先滚到能看见
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(finder, 300, scrollable: find.byType(Scrollable).first);
  }
  await tester.ensureVisible(finder.first);
  await tester.pumpAndSettle();
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

void main() {
  // 安卓的后台运行通道在测试里没有原生实现：回答“已允许”
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('komari/background'),
      (call) async => true,
    );
  });

  testWidgets('settings: update check finds a release and skips it', (tester) async {
    var fetched = 0;
    late SharedPreferences prefs;
    prefs = await _pump(
      tester,
      const SettingsPage(),
      overrides: [
        updateCheckerProvider.overrideWith(
          (ref) => UpdateChecker(
            ref.watch(prefsProvider),
            fetch: () async {
              fetched++;
              return const AppRelease(version: '9.9.0', pageUrl: 'https://example.invalid', notes: '- New thing');
            },
          ),
        ),
      ],
    );
    expect(find.text('Background running'), findsOneWidget);
    expect(find.text('Allowed, not limited by battery optimization'), findsOneWidget);
    expect(find.text('Auto-start and background'), findsOneWidget);

    await _tap(tester, find.text('Check for updates'));
    expect(fetched, 1);
    expect(find.text('Version 9.9.0 is available'), findsOneWidget);
    expect(find.text('• New thing'), findsOneWidget);
    await _tap(tester, find.text('Skip this version'));
    expect(find.text('Version 9.9.0 is available'), findsNothing);
    expect(prefs.getString('update.skipped'), '9.9.0');

    await _tap(tester, find.text('Check for updates automatically'));
    expect(prefs.getBool(UpdateChecker.autoKey), isFalse);
  });

  testWidgets('settings: up to date', (tester) async {
    await _pump(
      tester,
      const SettingsPage(),
      overrides: [
        updateCheckerProvider.overrideWith(
          (ref) => UpdateChecker(
            ref.watch(prefsProvider),
            fetch: () async => const AppRelease(version: '2.4.0', pageUrl: 'https://example.invalid'),
          ),
        ),
      ],
    );
    await _tap(tester, find.text('Check for updates'));
    expect(find.textContaining('latest version (2.4.0)'), findsOneWidget);
    // 等提示条自己消失，免得计时器留到测试结束
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
  });

  testWidgets('ssh terminal opens on the local prompt', (tester) async {
    await _pump(tester, const SshTerminalPage(initialInput: 'ssh root@192.0.2.1'));
    expect(find.byType(TerminalView), findsOneWidget);
    final terminal = tester.widget<TerminalView>(find.byType(TerminalView)).terminal;
    final screen = terminal.buffer.lines.toList().map((l) => l.toString()).join('\n');
    expect(screen, contains('komari:~\$ ssh root@192.0.2.1'));
    // 没连接时离开不用确认
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  });

  testWidgets('ssh keys page lists nothing yet', (tester) async {
    await _pump(tester, const SshKeysPage());
    expect(find.byType(SshKeysPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
