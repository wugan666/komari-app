import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:komari/api/komari_client.dart';
import 'package:komari/api/komari_exception.dart';
import 'package:komari/features/dashboard/dashboard_cards.dart';
import 'package:komari/features/node_detail/history_chart.dart';
import 'package:komari/features/node_detail/node_detail_page.dart';
import 'package:komari/flclash/dashboard/dashboard.dart';
import 'package:komari/flclash/ui/ui.dart' show Scaffold;
import 'package:komari/l10n/l10n.dart';
import 'package:komari/models/instance.dart';
import 'package:komari/models/node.dart';
import 'package:komari/state/instances.dart';
import 'package:komari/state/nodes.dart';
import 'package:komari/state/providers.dart';
import 'package:prism_ui/prism_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _instance = Instance(id: 'lab', name: 'lab', baseUrl: 'http://127.0.0.1:9', authMode: AuthMode.password);

class _FakeInstances extends InstancesNotifier {
  @override
  InstancesState build() => const InstancesState(list: [_instance], selectedId: 'lab');
}

final _soon = DateTime.now().add(const Duration(days: 10)).toUtc().toIso8601String();

class _FakeNodes extends NodesNotifier {
  @override
  NodesState build() => NodesState(
    loading: false,
    updatedAt: DateTime.now(),
    nodes: [
      Node({'uuid': 'n1', 'name': 'alpha', 'price': 10, 'billing_cycle': 30, 'currency': r'$', 'expired_at': _soon}),
      Node({'uuid': 'n2', 'name': 'beta', 'price': 100, 'billing_cycle': 365, 'currency': '€'}),
      Node({'uuid': 'n3', 'name': 'gamma', 'price': -1}),
    ],
    status: {
      'n1': NodeStatus({
        'online': true,
        'uptime': 3600,
        'ping': {
          '1': {'name': 'HK', 'avg': 30, 'loss': 0},
          '2': {'name': 'JP', 'avg': 50, 'loss': 12},
        },
      }),
      'n2': NodeStatus({'online': true, 'uptime': 864000}),
      'n3': NodeStatus({'online': false}),
    },
  );
}

/// A panel answering the metric RPCs from memory, counting the queries.
class _Panel extends KomariClient {
  _Panel() : super(instance: _instance);

  final queries = <Map<String, dynamic>>[];

  @override
  Future<dynamic> call(
    String method, [
    Map<String, dynamic>? params,
    Duration timeout = const Duration(seconds: 30),
  ]) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    List<Object> points(double value) => [
      [now - 120000, value, 1],
      [now - 60000, value * 2, 1],
    ];
    switch (method) {
      case 'public:listMetricDefinitions':
        return [
          for (final name in ['cpu.usage', 'memory.used', 'ping.latency_ms']) {'name': name, 'retention_days': 30},
        ];
      case 'public:queryMetrics':
        queries.add(params!);
        return {
          'series': [
            {'metric_key': 'cpu.usage', 'tags': <String, String>{}, 'points': points(10)},
            for (final task in ['1', '2'])
              {
                'metric_key': 'ping.latency_ms',
                'tags': {'task_id': task},
                'points': points(task == '1' ? 30 : 50),
              },
          ],
        };
      case 'public:getPingMetricStats':
        return {
          'stats': [
            {'task_id': '1', 'name': 'HK', 'avg': 30, 'loss': 0},
            {'task_id': '2', 'name': 'JP', 'avg': 50, 'loss': 12},
          ],
        };
    }
    throw const KomariException(KomariErrorKind.rpc, 'Method not found', code: -32601);
  }
}

Future<void> _pump(WidgetTester tester, Widget page, {KomariClient? client}) async {
  SharedPreferences.setMockInitialValues({});
  FlutterSecureStorage.setMockInitialValues({});
  final shared = await SharedPreferences.getInstance();
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 2.75;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        prefsProvider.overrideWithValue(shared),
        instancesProvider.overrideWith(_FakeInstances.new),
        clientProvider.overrideWithValue(client),
        nodesProvider.overrideWith(_FakeNodes.new),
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
}

void main() {
  testWidgets('node detail: history waits while covered, custom range, aggregation, legend', (tester) async {
    final panel = _Panel();
    await _pump(tester, const NodeDetailPage(uuid: 'n1'), client: panel);
    expect(panel.queries, hasLength(1));
    expect(find.text('10m'), findsOneWidget);

    // A page pushed over the node's holds back the minute's refresh...
    unawaited(rootNavigatorKey.currentState!.push(PageRouteBuilder<void>(pageBuilder: (_, _, _) => const SizedBox())));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 61));
    expect(panel.queries, hasLength(1));
    // ...which comes once it's gone.
    rootNavigatorKey.currentState!.pop();
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 61));
    await tester.pumpAndSettle();
    expect(panel.queries, hasLength(2));

    await tester.tap(find.text('Custom range'));
    await tester.pumpAndSettle();
    expect(find.text('Start'), findsOneWidget);
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    expect(panel.queries.last.containsKey('start'), isTrue);
    expect(panel.queries.last.containsKey('hours'), isFalse);

    await tester.tap(find.text('Avg').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('P95').last);
    await tester.pumpAndSettle();
    expect(panel.queries.last['aggregation'], 'p95');

    await tester.tap(find.text('1h'));
    await tester.pumpAndSettle();
    expect(panel.queries.last['hours'], 1);

    final legend = find.descendant(of: find.byType(HistoryChart), matching: find.text('HK'));
    await tester.ensureVisible(legend.first);
    await tester.pumpAndSettle();
    await tester.tap(legend.first);
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(legend.first).style?.decoration, TextDecoration.lineThrough);
    // The last line shown stays.
    final other = find.descendant(of: find.byType(HistoryChart), matching: find.text('JP'));
    await tester.tap(other.first);
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(other.first).style?.decoration, isNot(TextDecoration.lineThrough));
  });

  testWidgets('overview: cost, uptime and ping cards', (tester) async {
    await _pump(
      tester,
      Scaffold(
        title: 'cards',
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: const [
            CostCard(size: DashboardCardSize.medium),
            CostCard(size: DashboardCardSize.small),
            UptimeCard(size: DashboardCardSize.medium),
            PingOverviewCard(size: DashboardCardSize.medium),
          ],
        ),
      ),
    );
    expect(find.text(r'$10.00/mo'), findsNWidgets(2));
    expect(find.text('€100.00/yr'), findsOneWidget);
    expect(find.text('€8.33/mo'), findsOneWidget);
    expect(find.text('1 node due within 30 days'), findsNWidgets(2));
    expect(find.text('1 node restarted within 24 hours'), findsOneWidget);
    expect(find.text('Longest uptime'), findsOneWidget);
    expect(find.text('40.0 ms'), findsOneWidget);
    expect(find.text('6.0% loss'), findsOneWidget);
    expect(overviewCards.map((spec) => spec.id), containsAll(['cost', 'uptime', 'ping']));
  });
}
