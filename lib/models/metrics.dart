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

/// 历史图表的时间范围
enum MetricRange {
  hour1(1),
  hour6(6),
  day1(24),
  day7(168),
  day30(720);

  const MetricRange(this.hours);
  final int hours;
}
