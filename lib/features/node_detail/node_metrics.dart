import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../api/komari_client.dart';
import '../../api/komari_exception.dart';
import '../../models/metrics.dart';
import '../../util/json.dart';
import '../dashboard/speed_history.dart';

/// What a panel's metric definitions (public:listMetricDefinitions) tell:
/// the keys it knows and how long it keeps them.
class MetricCatalog {
  const MetricCatalog({this.names, this.retention});

  /// Null when the panel can't list its definitions.
  final Set<String>? names;

  /// The longest any metric is kept, as the web panel reads it.
  final Duration? retention;

  bool has(String key) => names?.contains(key) ?? false;

  static MetricCatalog parse(Object? json) {
    final names = <String>{};
    var days = 0;
    for (final item in asList(json)) {
      final map = asMap(item);
      final name = asString(map['name']);
      if (name != null && name.isNotEmpty) names.add(name);
      final keep = asInt(map['retention_days']) ?? 0;
      if (keep > days) days = keep;
    }
    return MetricCatalog(
      names: names.isEmpty ? null : names,
      retention: days > 0 ? Duration(days: days) : null,
    );
  }
}

/// The history of one node over a [range], reloaded each minute while
/// [active], as the Swift MetricsLoader keeps it.
class NodeMetrics extends ChangeNotifier {
  NodeMetrics({required KomariClient client, required this.uuid}) : _client = client;

  final String uuid;
  KomariClient _client;

  /// Keys every panel with public:queryMetrics knows.
  static const baseKeys = [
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
    'ping.latency_ms',
  ];

  /// Keys only some panels define, asked for only when the definitions name
  /// them: one unknown key fails a whole query.
  static const optionalKeys = ['gpu.usage', 'gpu.temperature', 'gpu.memory.used', 'gpu.memory.total', 'temperature'];

  /// The optional keys tried, as before, on a panel that lists no definitions.
  static const _guessedKeys = ['gpu.usage', 'gpu.temperature'];

  static const _period = Duration(seconds: 60);
  static const _maxPoints = 300;

  /// Keys each panel turned down as unknown, left out of its later queries:
  /// controllers of other versions name some metrics differently.
  static final _unknown = <String, Set<String>>{};

  /// Each panel's definitions, asked for once.
  static final _catalogs = <String, Future<MetricCatalog>>{};

  /// Panels that turned down an aggregation other than the average.
  static final _averageOnly = <String>{};

  MetricRange _range = MetricRange.hour1;
  MetricWindow? _window;
  MetricAggregation _aggregation = MetricAggregation.avg;
  MetricCatalog _catalog = const MetricCatalog();
  Map<String, List<MetricSeries>> _series = const {};
  List<PingMetricStat> _pingStats = const [];
  bool _loading = false;
  bool _loaded = false;
  String? _error;
  int _version = 0;
  int _request = 0;
  Timer? _timer;
  bool _active = false;
  bool _disposed = false;

  /// When the last load started, which the next one counts from.
  DateTime? _startedAt;

  /// When data last came back, null once what it covered changes.
  DateTime? _loadedAt;

  KomariClient get client => _client;

  /// Carries on with [client], as after a silent re-login, and reloads.
  set client(KomariClient client) {
    if (identical(client, _client)) return;
    final samePanel = client.origin == _client.origin;
    _client = client;
    _request++;
    _loading = false;
    _loadedAt = null;
    if (!samePanel) {
      _catalog = const MetricCatalog();
      _series = const {};
      _pingStats = const [];
      _loaded = false;
    }
    if (_active) {
      unawaited(load());
    } else {
      _notify();
    }
  }

  MetricRange get range => _range;

  /// The window of [MetricRange.custom], once one is chosen.
  MetricWindow? get window => _window;
  MetricAggregation get aggregation => _aggregation;

  /// False once the panel turned down an aggregation: the choice is hidden.
  bool get aggregationSupported => !_averageOnly.contains(_client.origin);

  /// How far back the panel keeps history, when its definitions tell.
  Duration? get retention => _catalog.retention;

  bool get loading => _loading;

  /// Whether a load has come back, with data or without.
  bool get loaded => _loaded;
  String? get error => _error;

  /// Advances with each set of data that comes back.
  int get version => _version;
  List<PingMetricStat> get pingStats => _pingStats;
  List<MetricSeries> get pingSeries => _series['ping.latency_ms'] ?? const [];

  set range(MetricRange range) {
    if (range == _range || (range == MetricRange.custom && _window == null)) return;
    _range = range;
    _loadedAt = null;
    _notify();
    unawaited(load());
  }

  /// Shows [window] as the custom range.
  void showWindow(MetricWindow window) {
    if (_range == MetricRange.custom && window == _window) return;
    _window = window;
    _range = MetricRange.custom;
    _loadedAt = null;
    _notify();
    unawaited(load());
  }

  set aggregation(MetricAggregation aggregation) {
    if (aggregation == _aggregation) return;
    _aggregation = aggregation;
    _loadedAt = null;
    _notify();
    unawaited(load());
  }

  /// Whether the history refreshes: off while the app is in the background
  /// or another page covers this one. Turned back on, it loads once if what
  /// it shows is a minute old.
  set active(bool active) {
    if (active == _active || _disposed) return;
    _active = active;
    if (!active) {
      _timer?.cancel();
      _timer = null;
    } else if (!_loading && _stale) {
      unawaited(load());
    } else {
      _arm();
    }
  }

  bool get active => _active;

  /// A custom window lies in the past and stays as it was loaded.
  bool get _stale {
    final at = _loadedAt;
    if (at == null) return true;
    return _range != MetricRange.custom && DateTime.now().difference(at) >= _period;
  }

  /// Sets the next load a period after the last one started.
  void _arm() {
    _timer?.cancel();
    _timer = null;
    if (!_active || _disposed || _range == MetricRange.custom) return;
    final started = _startedAt;
    final wait = started == null ? Duration.zero : _period - DateTime.now().difference(started);
    _timer = Timer(wait.isNegative ? Duration.zero : wait, () => unawaited(load()));
  }

  Map<String, Object>? get _windowParams {
    if (_range == MetricRange.custom) return _window?.params;
    return {'hours': _range.hours!};
  }

  Future<void> load() async {
    final window = _windowParams;
    if (window == null || _disposed) return;
    final request = ++_request;
    final client = _client;
    _startedAt = DateTime.now();
    _arm();
    _loading = true;
    _notify();
    try {
      _catalog = await _catalogOf(client);
      if (_disposed || request != _request) return;
      final results = await Future.wait([_query(client, window), _pingStatsOf(client, window)]);
      if (_disposed || request != _request) return;
      final list = results[0] as List<MetricSeries>;
      final stats = [...results[1] as List<PingMetricStat>]..sort((a, b) => (a.name ?? '').compareTo(b.name ?? ''));
      final grouped = <String, List<MetricSeries>>{};
      for (final series in list) {
        (grouped[series.key] ??= []).add(series);
      }
      for (final list in grouped.values) {
        list.sort((a, b) => _deviceOf(a).compareTo(_deviceOf(b)));
      }
      _series = grouped;
      _pingStats = stats;
      _error = null;
      _loadedAt = DateTime.now();
      _version++;
    } catch (error) {
      if (_disposed || request != _request) return;
      if (error is KomariException && error.isUnsupported) {
        // A panel without metric history (an older Komari): the charts stay empty.
        _series = const {};
        _pingStats = const [];
        _error = null;
        _loadedAt = DateTime.now();
      } else {
        _error = error.toString();
      }
    }
    _loading = false;
    _loaded = true;
    _notify();
  }

  static int _deviceOf(MetricSeries series) => int.tryParse(series.tags['device_index'] ?? '') ?? 0;

  static Future<MetricCatalog> _catalogOf(KomariClient client) {
    final origin = client.origin;
    return _catalogs[origin] ??= () async {
      try {
        return MetricCatalog.parse(await client.call('public:listMetricDefinitions'));
      } on KomariException catch (error) {
        // A lost connection or a failing server says nothing of the panel: ask again next time.
        if (error.kind == KomariErrorKind.network || error.kind == KomariErrorKind.http) _catalogs.remove(origin);
        return const MetricCatalog();
      } catch (_) {
        return const MetricCatalog();
      }
    }();
  }

  Future<List<MetricSeries>> _query(KomariClient client, Map<String, Object> window) async {
    final unknown = _unknown.putIfAbsent(client.origin, () => {});
    final catalog = _catalog;
    final keys = catalog.names == null
        ? [...baseKeys, ..._guessedKeys]
        : [
            for (final key in [...baseKeys, ...optionalKeys])
              if (catalog.has(key)) key,
          ];
    while (true) {
      final wanted = [
        for (final key in keys)
          if (!unknown.contains(key)) key,
      ];
      if (wanted.isEmpty) return const [];
      final aggregation = _aggregation;
      try {
        final result = asMap(
          await client.call('public:queryMetrics', {
            'metric_keys': wanted,
            'entity_id': uuid,
            ...window,
            'max_points': _maxPoints,
            'aggregation': aggregation.name,
            'fill_empty': true,
          }),
        );
        return asList(result['series']).map((item) => MetricSeries.fromJson(asMap(item))).toList();
      } on KomariException catch (error) {
        final key = RegExp(r'unknown metric key: (\S+)').firstMatch(error.message)?.group(1);
        if (key != null && wanted.contains(key)) {
          unknown.add(key);
          continue;
        }
        if (aggregation != MetricAggregation.avg && error.message.toLowerCase().contains('aggregation')) {
          _averageOnly.add(client.origin);
          _aggregation = MetricAggregation.avg;
          continue;
        }
        rethrow;
      }
    }
  }

  Future<List<PingMetricStat>> _pingStatsOf(KomariClient client, Map<String, Object> window) async {
    try {
      final result = asMap(
        await client.call('public:getPingMetricStats', {'entity_id': uuid, ...window, 'max_points': _maxPoints}),
      );
      return asList(result['stats']).map((item) => PingMetricStat(asMap(item))).toList();
    } catch (_) {
      return const [];
    }
  }

  /// Every series of [key]: one per GPU, or per ping task.
  List<MetricSeries> seriesOf(String key) => _series[key] ?? const [];

  /// The points of [key] that carry a value.
  List<MetricPoint> points(String key) => valuesOf(_series[key]?.firstOrNull);

  /// The points of [series] that carry a value.
  static List<MetricPoint> valuesOf(MetricSeries? series) => [
    for (final point in series?.points ?? const <MetricPoint>[])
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
    _timer?.cancel();
    _timer = null;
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
      uuid != oldWidget.uuid || metrics != oldWidget.metrics || speed != oldWidget.speed;
}
