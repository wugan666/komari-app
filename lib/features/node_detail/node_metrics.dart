import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../api/komari_client.dart';
import '../../api/komari_exception.dart';
import '../../models/metrics.dart';
import '../dashboard/speed_history.dart';

/// The history of one node over a [range], reloaded each minute, as the
/// Swift MetricsLoader keeps it.
class NodeMetrics extends ChangeNotifier {
  NodeMetrics({required this.client, required this.uuid});

  final KomariClient client;
  final String uuid;

  static const keys = [
    'cpu.usage',
    'memory.used',
    'swap.used',
    'disk.used',
    'net.in.rate',
    'net.out.rate',
    'load.average',
    'connections.tcp',
    'connections.udp',
    'process.count',
    'gpu.usage',
    'gpu.temperature',
    'ping.latency_ms',
  ];

  static const _period = Duration(seconds: 60);

  /// Keys each panel turned down as unknown, left out of its later queries:
  /// controllers of other versions name some metrics differently, and one
  /// unknown key fails the whole query.
  static final _unknown = <String, Set<String>>{};

  MetricRange _range = MetricRange.hour1;
  Map<String, List<MetricSeries>> _series = const {};
  List<PingMetricStat> _pingStats = const [];
  bool _loading = false;
  bool _loaded = false;
  String? _error;
  int _version = 0;
  int _request = 0;
  Timer? _timer;
  bool _disposed = false;

  MetricRange get range => _range;
  bool get loading => _loading;

  /// Whether a load has come back, with data or without.
  bool get loaded => _loaded;
  String? get error => _error;

  /// Advances with each set of data that comes back.
  int get version => _version;
  List<PingMetricStat> get pingStats => _pingStats;
  List<MetricSeries> get pingSeries => _series['ping.latency_ms'] ?? const [];

  set range(MetricRange range) {
    if (range == _range) return;
    _range = range;
    _notify();
    load();
  }

  void start() {
    if (_timer != null) return;
    load();
    _timer = Timer.periodic(_period, (_) => load());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> load() async {
    final request = ++_request;
    final range = _range;
    _loading = true;
    _notify();
    try {
      final results = await Future.wait([
        _query(range.hours),
        client
            .pingStats(uuid: uuid, hours: range.hours)
            .catchError((Object _) => <PingMetricStat>[]),
      ]);
      if (_disposed || request != _request) return;
      final list = results[0] as List<MetricSeries>;
      final stats = [...results[1] as List<PingMetricStat>]
        ..sort((a, b) => (a.name ?? '').compareTo(b.name ?? ''));
      final grouped = <String, List<MetricSeries>>{};
      for (final series in list) {
        (grouped[series.key] ??= []).add(series);
      }
      _series = grouped;
      _pingStats = stats;
      _error = null;
      _version++;
    } catch (error) {
      if (_disposed || request != _request) return;
      _error = error.toString();
    }
    _loading = false;
    _loaded = true;
    _notify();
  }

  Future<List<MetricSeries>> _query(int hours) async {
    final unknown = _unknown.putIfAbsent(client.origin, () => {});
    while (true) {
      final wanted = [
        for (final key in keys)
          if (!unknown.contains(key)) key,
      ];
      try {
        return await client.queryMetrics(uuid: uuid, keys: wanted, hours: hours);
      } on KomariException catch (error) {
        final key = RegExp(r'unknown metric key: (\S+)').firstMatch(error.message)?.group(1);
        if (key == null || !wanted.contains(key)) rethrow;
        unknown.add(key);
      }
    }
  }

  /// The points of [key] that carry a value.
  List<MetricPoint> points(String key) => [
    for (final point
        in _series[key]?.firstOrNull?.points ?? const <MetricPoint>[])
      if (point.value case final value? when value.isFinite) point,
  ];

  bool hasData(String key) => points(key).any((point) => point.value != 0);

  String pingName(String? taskId) {
    if (taskId == null) return '?';
    for (final stat in _pingStats) {
      if (stat.taskId == taskId) return stat.name ?? '#$taskId';
    }
    return '#$taskId';
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    stop();
    super.dispose();
  }
}

/// What the cards of a node's page share: its id, its history and the speed
/// the page has sampled since it opened.
class NodeDetailScope extends InheritedWidget {
  const NodeDetailScope({
    super.key,
    required this.uuid,
    required this.metrics,
    required this.speed,
    required super.child,
  });

  final String uuid;
  final NodeMetrics metrics;
  final ValueNotifier<SpeedHistory> speed;

  static NodeDetailScope of(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<NodeDetailScope>();
    assert(scope != null, 'No NodeDetailScope above this card');
    return scope!;
  }

  @override
  bool updateShouldNotify(NodeDetailScope oldWidget) =>
      uuid != oldWidget.uuid ||
      metrics != oldWidget.metrics ||
      speed != oldWidget.speed;
}
