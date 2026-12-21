import 'package:flutter_test/flutter_test.dart';
import 'package:komari/api/komari_client.dart';
import 'package:komari/api/komari_exception.dart';
import 'package:komari/features/dashboard/dashboard_cards.dart';
import 'package:komari/features/manage/manage_widgets.dart' show YMD;
import 'package:komari/features/node_detail/metric_window_dialog.dart';
import 'package:komari/features/node_detail/node_metrics.dart';
import 'package:komari/models/instance.dart';
import 'package:komari/models/metrics.dart';
import 'package:komari/models/node.dart';

/// A panel answering the metric RPCs from memory; [known] are the metric
/// keys it defines, [listsDefinitions] whether it has public:listMetricDefinitions.
class _Panel extends KomariClient {
  _Panel(String url, {required this.known, this.listsDefinitions = true, this.hasMetrics = true})
    : super(
        instance: Instance(id: url, name: url, baseUrl: url, authMode: AuthMode.password),
      );

  final Set<String> known;
  final bool listsDefinitions;
  final bool hasMetrics;
  final calls = <(String, Map<String, dynamic>?)>[];

  static const _missing = KomariException(KomariErrorKind.rpc, 'Method not found', code: -32601);

  List<Map<String, dynamic>?> paramsOf(String method) => [
    for (final (name, params) in calls)
      if (name == method) params,
  ];

  @override
  Future<dynamic> call(
    String method, [
    Map<String, dynamic>? params,
    Duration timeout = const Duration(seconds: 30),
  ]) async {
    calls.add((method, params));
    switch (method) {
      case 'public:listMetricDefinitions':
        if (!listsDefinitions) throw _missing;
        return [
          for (final name in known) {'name': name, 'retention_days': name == 'cpu.usage' ? 30 : 7},
        ];
      case 'public:queryMetrics':
        if (!hasMetrics) throw _missing;
        final keys = (params!['metric_keys'] as List).cast<String>();
        for (final key in keys) {
          if (!known.contains(key)) {
            throw KomariException(KomariErrorKind.rpc, 'unknown metric key: $key', code: -32602);
          }
        }
        return {
          'series': [
            for (final key in keys)
              {
                'metric_key': key,
                'tags': <String, String>{},
                'points': [
                  [1700000000000, 1.0, 1],
                  [1700000060000, 2.0, 1],
                ],
              },
          ],
        };
      case 'public:getPingMetricStats':
        return {'stats': <Object>[]};
    }
    throw _missing;
  }
}

void main() {
  group('MetricRange and MetricWindow', () {
    test('hours of each preset', () {
      expect(MetricRange.minute10.hours, closeTo(1 / 6, 1e-9));
      expect(MetricRange.hour1.hours, 1);
      expect(MetricRange.day30.hours, 720);
      expect(MetricRange.custom.hours, isNull);
    });

    test('capped to now and to what the panel keeps', () {
      final now = DateTime(2026, 12, 22, 12);
      expect(MetricWindow.capped(now, now, now: now), isNull);
      expect(MetricWindow.capped(now, now.subtract(const Duration(hours: 1)), now: now), isNull);
      expect(
        MetricWindow.capped(now.subtract(const Duration(hours: 2)), now.add(const Duration(hours: 5)), now: now),
        MetricWindow(now.subtract(const Duration(hours: 2)), now),
      );
      expect(
        MetricWindow.capped(DateTime(2026, 1, 1), now, now: now, retention: const Duration(days: 7)),
        MetricWindow(now.subtract(const Duration(days: 7)), now),
      );
      expect(
        MetricWindow.capped(DateTime(2026, 1, 1), DateTime(2026, 1, 2), now: now, retention: const Duration(days: 7)),
        isNull,
      );
    });

    test('params are RFC 3339 in UTC', () {
      final window = MetricWindow(DateTime.utc(2026, 1, 2, 3, 4), DateTime.utc(2026, 1, 2, 5, 6));
      expect(window.params, {'start': '2026-01-02T03:04:00.000Z', 'end': '2026-01-02T05:06:00.000Z'});
    });

    test('typed times', () {
      final day = YMD(2026, 3, 4);
      expect(metricWindowTime(day, ' 9:05 '), DateTime(2026, 3, 4, 9, 5));
      expect(metricWindowTime(day, '23:59'), DateTime(2026, 3, 4, 23, 59));
      expect(metricWindowTime(day, '24:00'), isNull);
      expect(metricWindowTime(day, '12:60'), isNull);
      expect(metricWindowTime(day, '1205'), isNull);
    });
  });

  group('NodeMetrics', () {
    const base = NodeMetrics.baseKeys;

    test('asks only for the metrics the panel defines', () async {
      final panel = _Panel('https://defs.test', known: {...base, 'temperature', 'gpu.memory.used'});
      final metrics = NodeMetrics(client: panel, uuid: 'n');
      await metrics.load();
      final queries = panel.paramsOf('public:queryMetrics');
      expect(queries, hasLength(1));
      final keys = queries.single!['metric_keys'] as List;
      expect(keys, containsAll(['temperature', 'gpu.memory.used', 'cpu.usage']));
      expect(keys, isNot(contains('gpu.usage')));
      expect(metrics.error, isNull);
      expect(metrics.retention, const Duration(days: 30));
      expect(metrics.points('temperature'), hasLength(2));
      metrics.dispose();
    });

    test('without definitions, drops the keys the panel turns down and remembers them', () async {
      final panel = _Panel('https://old.test', known: {...base}, listsDefinitions: false);
      final metrics = NodeMetrics(client: panel, uuid: 'n');
      await metrics.load();
      expect(metrics.error, isNull);
      final queries = panel.paramsOf('public:queryMetrics');
      expect(queries.last!['metric_keys'], base);
      for (final query in queries) {
        expect(query!['metric_keys'], isNot(contains('temperature')));
      }
      panel.calls.clear();
      final again = NodeMetrics(client: panel, uuid: 'n');
      await again.load();
      expect(panel.paramsOf('public:queryMetrics'), hasLength(1));
      metrics.dispose();
      again.dispose();
    });

    test('a panel without metric history leaves the charts empty, not an error', () async {
      final panel = _Panel('https://none.test', known: {...base}, hasMetrics: false);
      final metrics = NodeMetrics(client: panel, uuid: 'n');
      await metrics.load();
      expect(metrics.error, isNull);
      expect(metrics.loaded, isTrue);
      expect(metrics.seriesOf('cpu.usage'), isEmpty);
      metrics.dispose();
    });

    test('ranges, windows and aggregation reach the query', () async {
      final panel = _Panel('https://params.test', known: {...base});
      final metrics = NodeMetrics(client: panel, uuid: 'n');
      metrics.range = MetricRange.minute10;
      await metrics.load();
      expect(panel.paramsOf('public:queryMetrics').last!['hours'], closeTo(1 / 6, 1e-9));
      metrics.aggregation = MetricAggregation.p95;
      await metrics.load();
      expect(panel.paramsOf('public:queryMetrics').last!['aggregation'], 'p95');
      final window = MetricWindow(DateTime.utc(2026, 1, 1), DateTime.utc(2026, 1, 2));
      metrics.showWindow(window);
      await metrics.load();
      final last = panel.paramsOf('public:queryMetrics').last!;
      expect(last['start'], window.params['start']);
      expect(last.containsKey('hours'), isFalse);
      expect(metrics.range, MetricRange.custom);
      expect(panel.paramsOf('public:getPingMetricStats').last!['end'], window.params['end']);
      metrics.dispose();
    });

    test('a new client reloads', () async {
      final first = _Panel('https://swap.test', known: {...base});
      final second = _Panel('https://swap.test', known: {...base});
      final metrics = NodeMetrics(client: first, uuid: 'n')..active = true;
      await pumpEventQueue();
      expect(first.paramsOf('public:queryMetrics'), isNotEmpty);
      metrics.client = second;
      await pumpEventQueue();
      expect(second.paramsOf('public:queryMetrics'), hasLength(1));
      metrics.active = false;
      metrics.dispose();
    });
  });

  group('nodeCost', () {
    (double, double)? cost(num price, int cycle) => nodeCost(Node({'price': price, 'billing_cycle': cycle}));

    test('by billing cycle, as the web panel reckons it', () {
      expect(cost(10, 30), (10.0, 120.0));
      expect(cost(30, 90), (10.0, 120.0));
      expect(cost(60, 180), (10.0, 120.0));
      expect(cost(120, 365), (10.0, 120.0));
      expect(cost(240, 730), (10.0, 120.0));
      expect(cost(10, 0), (10.0, 120.0));
      final odd = cost(15, 45)!;
      expect(odd.$1, closeTo(10, 1e-9));
      expect(odd.$2, closeTo(15 * 365 / 45, 1e-9));
    });

    test('free, unpriced and one-time nodes cost nothing', () {
      expect(cost(-1, 30), isNull);
      expect(cost(0, 30), isNull);
      expect(cost(10, -1), isNull);
    });
  });
}
