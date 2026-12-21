import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:komari/api/komari_client.dart';
import 'package:komari/app/navigation.dart';
import 'package:komari/features/exec/exec_page.dart';
import 'package:komari/l10n/l10n.dart';
import 'package:komari/models/instance.dart';
import 'package:komari/models/node.dart';
import 'package:komari/state/instances.dart';
import 'package:komari/state/nodes.dart';
import 'package:komari/state/providers.dart';
import 'package:prism_ui/prism_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeClient extends KomariClient {
  _FakeClient()
    : super(
        instance: const Instance(id: 'lab', name: 'lab', baseUrl: 'http://127.0.0.1:9', authMode: AuthMode.password),
      );

  @override
  Future<dynamic> call(
    String method, [
    Map<String, dynamic>? params,
    Duration timeout = const Duration(seconds: 30),
  ]) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    return {
      'task_id': 't1',
      'results': [
        {'client': 'a', 'result': 'Linux', 'exit_code': 0, 'finished_at': '2026-12-21T10:00:00Z'},
      ],
    };
  }
}

class _FakeNodes extends NodesNotifier {
  @override
  NodesState build() => NodesState(
    loading: false,
    nodes: [
      Node({'uuid': 'a', 'name': 'devnode', 'region': 'SG', 'group': 'lab'}),
    ],
    status: {
      'a': NodeStatus({'online': true}),
    },
  );

  @override
  Future<void> refresh({bool forceNodes = false}) async {}
}

void main() {
  testWidgets('a batch command shows its output, keeps one run button and pops cleanly', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    // Wide: the test font's square glyphs overflow a phone's result header.
    tester.view.physicalSize = const Size(2400, 2340);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          prefsProvider.overrideWithValue(prefs),
          nodesProvider.overrideWith(_FakeNodes.new),
          clientProvider.overrideWithValue(_FakeClient()),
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
          onGenerateRoute: (settings) => HomeRoute(
            settings: settings,
            builder: (_) => const Center(child: Text('home')),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    pushPage(tester.element(find.text('home')), const ExecPage());
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText).first, 'uname');
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('devnode', findRichText: true).first);
    await tester.pumpAndSettle();
    final run = find.ancestor(of: find.text('Run'), matching: find.byType(FilledButton));
    expect(run, findsOneWidget);
    final row = find.ancestor(of: run, matching: find.byType(Row)).first;
    await tester.tap(run);
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pumpAndSettle();
    expect(find.text('Linux'), findsOneWidget);
    var count = 0;
    tester.renderObject<RenderFlex>(row).visitChildren((_) => count++);
    expect(count, 1);
    rootNavigatorKey.currentState!.pop();
    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
  });
}
