import '../util/dates.dart';
import '../util/format.dart';
import '../util/json.dart';

/// common:getNodes 返回的节点信息（{ uuid: node }）。字段名与主控 JSON 一致。
class Node {
  Node(this.json);

  final Map<String, dynamic> json;

  String get uuid => asString(json['uuid']) ?? '';
  String? get name => asString(json['name']);
  String? get cpuName => asString(json['cpu_name']);
  String? get virtualization => asString(json['virtualization']);
  String? get arch => asString(json['arch']);
  int? get cpuCores => asInt(json['cpu_cores']);
  String? get os => asString(json['os']);
  String? get kernelVersion => asString(json['kernel_version']);
  String? get gpuName => asString(json['gpu_name']);
  String get region => asString(json['region']) ?? '';
  double? get memTotal => asDouble(json['mem_total']);
  double? get swapTotal => asDouble(json['swap_total']);
  double? get diskTotal => asDouble(json['disk_total']);
  String? get version => asString(json['version']);
  int get weight => asInt(json['weight']) ?? 0;
  double? get price => asDouble(json['price']);
  int? get billingCycle => asInt(json['billing_cycle']);
  bool? get autoRenewal => asBool(json['auto_renewal']);
  String? get currency => asString(json['currency']);
  DateTime? get expiredAt => parseKomariDate(json['expired_at']);
  String get group => asString(json['group']) ?? '';
  String get tags => asString(json['tags']) ?? '';
  String? get publicRemark => asString(json['public_remark']);
  String? get remark => asString(json['remark']);
  bool get hidden => asBool(json['hidden']) ?? false;
  double? get trafficLimit => asDouble(json['traffic_limit']);
  String? get trafficLimitType => asString(json['traffic_limit_type']);
  String? get ipv4 => asString(json['ipv4']);
  String? get ipv6 => asString(json['ipv6']);
  DateTime? get lastSeenAt => parseKomariDate(json['last_seen_at']);

  String get displayName => (name ?? '').isNotEmpty ? name! : (uuid.length > 8 ? uuid.substring(0, 8) : uuid);
  bool get isRustAgent => (version ?? '').startsWith('rs-');

  List<String> get tagList => tags.split(RegExp('[;,]')).map((t) => t.trim()).where((t) => t.isNotEmpty).toList();

  /// 剩余天数；没有到期日或超过 10 年（视为长期）时为 null。
  int? get daysLeft {
    final at = expiredAt;
    if (at == null) return null;
    final days = (at.difference(DateTime.now()).inHours / 24).floor();
    return days > 3650 ? null : days;
  }
}

class PingSummary {
  PingSummary(this.json);
  final Map<String, dynamic> json;
  String? get name => asString(json['name']);
  double? get latest => asDouble(json['latest']);
  double? get avg => asDouble(json['avg']);
  double? get loss => asDouble(json['loss']);
  double? get min => asDouble(json['min']);
  double? get max => asDouble(json['max']);
}

/// common:getNodesLatestStatus 返回的实时状态（{ uuid: status }）。
class NodeStatus {
  NodeStatus(this.json);

  final Map<String, dynamic> json;

  bool get online => asBool(json['online']) ?? false;
  DateTime? get time => parseKomariDate(json['time']);
  double? get cpu => asDouble(json['cpu']);
  double? get gpu => asDouble(json['gpu']);
  double? get ram => asDouble(json['ram']);
  double? get ramTotal => asDouble(json['ram_total']);
  double? get swap => asDouble(json['swap']);
  double? get swapTotal => asDouble(json['swap_total']);
  double? get load => asDouble(json['load']);
  double? get load5 => asDouble(json['load5']);
  double? get load15 => asDouble(json['load15']);
  double? get temp => asDouble(json['temp']);
  double? get disk => asDouble(json['disk']);
  double? get diskTotal => asDouble(json['disk_total']);
  double? get netIn => asDouble(json['net_in']);
  double? get netOut => asDouble(json['net_out']);
  double? get netTotalUp => asDouble(json['net_total_up']);
  double? get netTotalDown => asDouble(json['net_total_down']);
  double? get process => asDouble(json['process']);
  double? get connections => asDouble(json['connections']);
  double? get connectionsUdp => asDouble(json['connections_udp']);
  double? get uptime => asDouble(json['uptime']);
  String? get trafficCycleMode => asString(json['traffic_cycle_mode']);

  Map<String, PingSummary> get ping =>
      asMap(json['ping']).map((key, value) => MapEntry(key, PingSummary(asMap(value))));

  double get cpuFraction => ((cpu ?? 0) / 100).clamp(0, 1).toDouble();
  double get ramFraction => Format.fraction(ram, ramTotal);
  double get diskFraction => Format.fraction(disk, diskTotal);
  double get swapFraction => Format.fraction(swap, swapTotal);

  /// 按节点的流量限制类型计算已用流量（sum/max/min/up/down）。
  double trafficUsed(String? type) {
    final up = netTotalUp ?? 0;
    final down = netTotalDown ?? 0;
    switch ((type ?? 'sum').toLowerCase()) {
      case 'max':
        return up > down ? up : down;
      case 'min':
        return up < down ? up : down;
      case 'up':
        return up;
      case 'down':
        return down;
      default:
        return up + down;
    }
  }
}
