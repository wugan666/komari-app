import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:komari/app/navigation.dart';
import 'package:komari/features/nodes/node_widgets.dart';
import 'package:komari/features/nodes/nodes_page.dart';
import 'package:komari/l10n/l10n.dart';
import 'package:komari/models/instance.dart';
import 'package:komari/models/node.dart';
import 'package:komari/shell/home_shell.dart';
import 'package:komari/state/instances.dart';
import 'package:komari/state/nodes.dart';
import 'package:komari/state/providers.dart';
import 'package:prism_ui/prism_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeNodes extends NodesNotifier {
  @override
  NodesState build() => NodesState(
    loading: false,
    nodes: [
      Node({
        'uuid': 'a',
        'name': 'Tokyo One',
        'region': 'JP',
        'group': 'lab',
        'tags': 'cn2;iplc',
        'expired_at': DateTime.now().add(const Duration(days: 20)).toUtc().toIso8601String(),
      }),
      Node({'uuid': 'b', 'name': 'Hong Kong Two', 'region': 'HK', 'group': 'prod'}),
      Node({'uuid': 'c', 'name': 'Seoul Three', 'region': 'KR'}),
    ],
    status: {
      for (final uuid in ['a', 'b', 'c'])
        uuid: NodeStatus({'online': uuid != 'c', 'cpu': 12.5, 'ram': 1, 'ram_total': 4}),
    },
  );

  @override
  Future<void> refresh({bool forceNodes = false}) async {}
}

class _FakeInstances extends InstancesNotifier {
  @override
  InstancesState build() => const InstancesState(
    list: [Instance(id: 'lab', name: 'lab', baseUrl: 'http://127.0.0.1:9', authMode: AuthMode.guest)],
    selectedId: 'lab',
  );
}

Future<void> _pumpNodes(
  WidgetTester tester, {
  Widget home = const NodesPage(),
  Map<String, Object> prefs = const {},
}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final shared = await SharedPreferences.getInstance();
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 2.75;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        prefsProvider.overrideWithValue(shared),
        nodesProvider.overrideWith(_FakeNodes.new),
        instancesProvider.overrideWith(_FakeInstances.new),
        clientProvider.overrideWithValue(null),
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
        onGenerateRoute: (settings) => HomeRoute(settings: settings, builder: (_) => home),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

Future<void> _checkTopBar(WidgetTester tester) async {
  // Style lives in the menu, as FlClash's: rows replace the cards.
  await _tap(tester, find.byTooltip('More'));
  await _tap(tester, find.text('Style'));
  await _tap(tester, find.text('List'));
  expect(find.byType(NodeCompactRow), findsNWidgets(3));
  await _tap(tester, find.byTooltip('More'));
  await _tap(tester, find.text('Style'));
  await _tap(tester, find.text('Cards'));
  expect(find.byType(NodeCard), findsNWidgets(3));

  // Group chips filter at one tap.
  await _tap(tester, find.text('lab'));
  expect(find.byType(NodeCard), findsOneWidget);
  await _tap(tester, find.text('All groups'));
  expect(find.byType(NodeCard), findsNWidgets(3));

  // Search opens a field and filters as it is typed.
  await _tap(tester, find.byTooltip('Search'));
  await tester.enterText(find.byType(EditableText).first, 'Seoul');
  await tester.pumpAndSettle();
  expect(find.byType(NodeCard), findsOneWidget);
}

void main() {
  testWidgets('the nodes page top bar answers taps, also after a page comes and goes', (tester) async {
    await _pumpNodes(tester);
    expect(find.byType(NodeCard), findsNWidgets(3));
    await _checkTopBar(tester);

    await tester.pumpWidget(const SizedBox());
    await _pumpNodes(tester);
    final context = tester.element(find.byType(NodesPage));
    pushPage(context, const Center(child: Text('pushed')));
    await tester.pumpAndSettle();
    expect(find.text('pushed'), findsOneWidget);
    rootNavigatorKey.currentState!.pop();
    await tester.pumpAndSettle();
    await _checkTopBar(tester);
  });

  testWidgets('a page pushed from one tab leaves the other tabs\' bar buttons where they are', (tester) async {
    await _pumpNodes(tester, home: const HomeShell());
    // The overview is in view; the nodes tab, with its layout button, is not.
    // A button lifted into the overlay has left the tabs' stack.
    bool liftedOut() {
      final button = tester.renderObject(
        find
            .descendant(
              of: find.byType(NodesPage, skipOffstage: false),
              matching: find.byTooltip('Search', skipOffstage: false),
            )
            .first,
      );
      for (RenderObject? up = button.parent; up != null; up = up.parent) {
        if (up is RenderIndexedStack) return false;
      }
      return true;
    }

    expect(liftedOut(), isFalse);
    final context = tester.element(find.byType(HomeShell));
    pushPage(context, const Center(child: Text('pushed')));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      expect(liftedOut(), isFalse);
    }
    await tester.pumpAndSettle();
    expect(find.text('pushed'), findsOneWidget);
    expect(liftedOut(), isFalse);
  });

  testWidgets('grid cards side by side share one height', (tester) async {
    // The first node's footer wraps (expiry, tags); its neighbour's doesn't.
    await _pumpNodes(tester, prefs: {'nodes.layout': 'grid'});
    final cards = find.byType(NodeGridCard);
    expect(cards, findsNWidgets(3));
    expect(tester.getSize(cards.at(1)).height, tester.getSize(cards.at(0)).height);
    expect(tester.getTopLeft(cards.at(1)).dy, tester.getTopLeft(cards.at(0)).dy);
  });

  testWidgets('size and icon style from the menu change the cards', (tester) async {
    await _pumpNodes(tester);
    expect(find.byType(NodeFooter), findsNWidgets(3));
    await _tap(tester, find.byTooltip('More'));
    await _tap(tester, find.text('Size'));
    await _tap(tester, find.text('Compact'));
    expect(find.byType(NodeFooter), findsNothing);
    await _tap(tester, find.byTooltip('More'));
    await _tap(tester, find.text('Icon style'));
    await _tap(tester, find.text('Region code'));
    expect(find.text('JP'), findsOneWidget);
  });
}
