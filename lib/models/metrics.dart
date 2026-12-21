import '../util/dates.dart';
import '../util/json.dart';

/// 指标点。主控 1.7 起线上格式是 points_v1：[unix_ms, value|null, count, labels?]；旧格式是 {time, value}。
class MetricPoint {
  const MetricPoint(this.time, this.value);

  final DateTime time;
  final double? value;

  static MetricPoint? fromJson(Object? json) {
    if (json is List && json.isNotEmpty) {
      final ms = asDouble(json[0]);
      if (ms == null) return null;
      return MetricPoint(DateTime.fromMillisecondsSinceEpoch(ms.toInt()), json.length > 1 ? asDouble(json[1]) : null);
    }
    final map = asMap(json);
    final time = parseKomariDate(map['time']);
    if (time == null) return null;
    return MetricPoint(time, asDouble(map['value']));
  }
}

/// public:queryMetrics 的一条序列
class MetricSeries {
  MetricSeries({required this.key, required this.tags, required this.unit, required this.points});

  final String key;
  final Map<String, String> tags;
  final String? unit;
  final List<MetricPoint> points;

  String? get taskId => tags['task_id'];
  List<MetricPoint> get validPoints => points.where((p) => p.value != null).toList();

  factory MetricSeries.fromJson(Map<String, dynamic> json) => MetricSeries(
    key: asString(json['metric_key']) ?? '',
    tags: asMap(json['tags']).map((k, v) => MapEntry(k, asString(v) ?? '')),
    unit: asString(json['unit']),
    points: asList(json['points']).map(MetricPoint.fromJson).whereType<MetricPoint>().toList(),
  );
}

/// public:getPingMetricStats 的一项
class PingMetricStat {
  PingMetricStat(this.json);
  final Map<String, dynamic> json;
  String? get taskId => asString(json['task_id']);
  String? get name => asString(json['name']);
  String? get type => asString(json['type']);
  int? get total => asInt(json['total']);
  int? get valid => asInt(json['valid']);
  double? get loss => asDouble(json['loss']);
  double? get min => asDouble(json['min']);
  double? get max => asDouble(json['max']);
  double? get avg => asDouble(json['avg']);
  double? get latest => asDouble(json['latest']);
  double? get p50 => asDouble(json['p50']);
  double? get p99 => asDouble(json['p99']);
}

/// 历史图表的时间范围；[custom] 的起止由用户选（见 [MetricWindow]）
enum MetricRange {
  minute10(Duration(minutes: 10)),
  hour1(Duration(hours: 1)),
  hour6(Duration(hours: 6)),
  day1(Duration(days: 1)),
  day7(Duration(days: 7)),
  day30(Duration(days: 30)),
  custom(null);

  const MetricRange(this.span);

  /// How far back from now the range reaches; null for [custom].
  final Duration? span;

  /// The lookback of public:queryMetrics / getPingMetricStats, in hours
  /// (whole where it can be, as older panels sent).
  num? get hours {
    final minutes = span?.inMinutes;
    if (minutes == null) return null;
    return minutes % 60 == 0 ? minutes ~/ 60 : minutes / 60;
  }
}

/// A fixed stretch of history, from [start] to [end].
class MetricWindow {
  const MetricWindow(this.start, this.end);

  final DateTime start;
  final DateTime end;

  Duration get span => end.difference(start);

  /// The RFC 3339 start and end the metric RPCs take.
  Map<String, Object> get params => {'start': start.toUtc().toIso8601String(), 'end': end.toUtc().toIso8601String()};

  /// [start] to [end] cut to what the panel keeps: no later than [now], no
  /// earlier than [retention] before it. Null when the end is not after the
  /// start, or nothing of the window is left.
  static MetricWindow? capped(DateTime start, DateTime end, {required DateTime now, Duration? retention}) {
    if (!end.isAfter(start)) return null;
    final last = end.isAfter(now) ? now : end;
    final oldest = retention == null ? null : now.subtract(retention);
    final first = oldest != null && start.isBefore(oldest) ? oldest : start;
    return last.isAfter(first) ? MetricWindow(first, last) : null;
  }

  @override
  bool operator ==(Object other) => other is MetricWindow && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);
}

/// How public:queryMetrics folds the samples of a bucket into one point; the
/// panel's default is [avg].
enum MetricAggregation { avg, min, max, p50, p95, p99 }
