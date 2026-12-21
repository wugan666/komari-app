import 'dart:math' as math;

import '../../l10n/l10n.dart';
import '../../util/dates.dart';
import '../../util/json.dart';
import '../manage/manage_widgets.dart';

/// admin:getClientTraffic 的结果（clientTrafficResponse）
class TrafficLedger {
  TrafficLedger(this.json);

  final Map<String, dynamic> json;

  String get uuid => asString(json['uuid']) ?? '';
  String get mode {
    final value = (asString(json['mode']) ?? '').trim();
    return value.isEmpty ? 'agent' : value;
  }

  int get resetDay => asInt(json['reset_day']) ?? 1;
  int get intervalDays => asInt(json['interval_days']) ?? 30;
  DateTime? get cycleStartAt => parseKomariDate(json['cycle_start_at']);
  DateTime? get cycleEndAt => parseKomariDate(json['cycle_end_at']);
  int get accumulatedUp => asInt(json['accumulated_up']) ?? 0;
  int get accumulatedDown => asInt(json['accumulated_down']) ?? 0;
  int get offsetUp => asInt(json['offset_up']) ?? 0;
  int get offsetDown => asInt(json['offset_down']) ?? 0;
  int get effectiveUp => asInt(json['effective_up']) ?? 0;
  int get effectiveDown => asInt(json['effective_down']) ?? 0;
  bool get hasBaseline => asBool(json['has_baseline']) ?? false;
  DateTime? get calibratedAt => parseKomariDate(json['calibrated_at']);
  int get trafficLimit => asInt(json['traffic_limit']) ?? 0;
  bool get agentMonthRotate => asBool(json['agent_month_rotate']) ?? false;
  int get agentMonthRotateDay => asInt(json['agent_month_rotate_day']) ?? 0;

  bool get isServerManaged => mode != 'agent';

  String get quotaType {
    final type = (asString(json['traffic_limit_type']) ?? '').trim();
    return type.isEmpty ? 'sum' : type;
  }

  /// 节点自己的时区；空或 "Local" 表示跟随全局设置
  String? get configuredTimezone {
    final zone = (asString(json['timezone']) ?? '').trim();
    return zone.isEmpty || zone == 'Local' ? null : zone;
  }

  String? get anchorDateText {
    final date = asString(json['anchor_date']) ?? '';
    if (date.isNotEmpty) return date;
    final at = asString(json['anchor_at']) ?? '';
    if (at.length >= 10) return at.substring(0, 10);
    return null;
  }
}

/// 某一天的上传 / 下载
class TrafficDay {
  const TrafficDay(this.date, this.up, this.down);

  final DateTime date;
  final double up;
  final double down;

  double get total => up + down;
}

/// 校准输入：未填 / 无效 / 数值
sealed class CalibrationValue {
  const CalibrationValue();
}

class CalibrationAbsent extends CalibrationValue {
  const CalibrationAbsent();
}

class CalibrationInvalid extends CalibrationValue {
  const CalibrationInvalid();
}

class CalibrationNumber extends CalibrationValue {
  const CalibrationNumber(this.value);
  final int value;
}

/// 文案与单位（utils/unitHelper.ts 的移植）
abstract final class TrafficText {
  static const modes = ['agent', 'monthly', 'fixed_days', 'manual'];
  static const limitTypes = ['sum', 'max', 'min', 'up', 'down'];
  static const timezoneSuggestions = [
    'UTC', 'Asia/Shanghai', 'Asia/Hong_Kong', 'Asia/Taipei', 'Asia/Tokyo', 'Asia/Singapore', //
    'Asia/Jakarta', 'Asia/Kolkata', 'Europe/London', 'Europe/Berlin', 'America/New_York',
    'America/Los_Angeles', 'Australia/Sydney',
  ];

  static String modeTitle(AppLocalizations l10n, String mode) => switch (mode) {
        'agent' => l10n.trafficModeAgent,
        'monthly' => l10n.trafficModeMonthly,
        'fixed_days' => l10n.trafficModeFixedDays,
        'manual' => l10n.trafficModeManual,
        _ => mode,
      };

  static String limitTypeTitle(AppLocalizations l10n, String type) => switch (type) {
        'sum' => l10n.trafficLimitSum,
        'max' => l10n.trafficLimitMax,
        'min' => l10n.trafficLimitMin,
        'up' => l10n.trafficLimitUp,
        'down' => l10n.trafficLimitDown,
        _ => type,
      };

  static double quotaUsed(String type, double up, double down) => switch (type) {
        'up' => up,
        'down' => down,
        'max' => math.max(up, down),
        'min' => math.min(up, down),
        _ => up + down,
      };

  static const _units = ['B', 'KB', 'MB', 'GB', 'TB', 'PB'];

  /// formatBytes：B 不带小数；≥1 GB 两位小数；其余超过 99.99 时一位小数，否则两位
  static String formatBytes(num bytes) {
    if (!bytes.isFinite) return '0 B';
    var size = bytes.toDouble();
    var index = 0;
    while (size >= 1024 && index < _units.length - 1) {
      size /= 1024;
      index++;
    }
    if (index == 0) return '${size.round()} B';
    if (index >= 2 && bytes >= 1024 * 1024 * 1024) return '${size.toStringAsFixed(2)} ${_units[index]}';
    if (size > 99.99) return '${size.toStringAsFixed(1)} ${_units[index]}';
    return '${size.toStringAsFixed(2)} ${_units[index]}';
  }

  static String signedBytes(num value) {
    if (value == 0) return '0 B';
    final formatted = formatBytes(value.abs());
    return value > 0 ? '+$formatted' : '-$formatted';
  }

  static final List<(String, double)> _byteUnits = () {
    const groups = <(List<String>, double)>[
      (['b', 'byte', 'bytes'], 1),
      (['k', 'kb', 'ki', 'kib', 'kilobyte'], 1024),
      (['m', 'mb', 'mi', 'mib', 'megabyte'], 1048576),
      (['g', 'gb', 'gi', 'gib', 'gigabyte'], 1073741824),
      (['t', 'tb', 'ti', 'tib', 'terabyte'], 1099511627776),
      (['p', 'pb', 'pi', 'pib', 'petabyte'], 1125899906842624),
    ];
    final units = <(String, double)>[
      for (final (names, multiplier) in groups)
        for (final name in names) (name, multiplier),
    ];
    // 最长的单位优先匹配（与网页 stringToBytes 相同）
    units.sort((a, b) => b.$1.length.compareTo(a.$1.length));
    return units;
  }();

  static final _sizeNumber = RegExp(r'^(?:\d+(?:\.\d*)?|\.\d+)$');

  /// stringToBytes：空字符串为 0；无法解析返回 null
  static int? parseBytes(String text) {
    if (text.trim().isEmpty) return 0;
    final clean = text.toLowerCase().replaceAll(',', '').replaceAll(RegExp(r'\s'), '');
    var multiplier = 1.0;
    var numeric = clean;
    for (final (unit, value) in _byteUnits) {
      if (clean.endsWith(unit)) {
        multiplier = value;
        numeric = clean.substring(0, clean.length - unit.length);
        break;
      }
    }
    if (numeric.isEmpty) numeric = '1';
    if (!_sizeNumber.hasMatch(numeric)) return null;
    final value = double.tryParse(numeric);
    if (value == null || !value.isFinite) return null;
    final result = (value * multiplier).roundToDouble();
    if (!result.isFinite || result >= 9.0e18) return null;
    return result.toInt();
  }

  /// parseCalibrationValue：signed 时允许 +/- 前缀
  static CalibrationValue parseCalibration(String text, {required bool signed}) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return const CalibrationAbsent();
    if (signed && trimmed.startsWith('-')) {
      if (trimmed.length == 1) return const CalibrationInvalid();
      final parsed = parseBytes(trimmed.substring(1));
      return parsed == null ? const CalibrationInvalid() : CalibrationNumber(-parsed);
    }
    if (signed && trimmed == '+') return const CalibrationInvalid();
    final parsed = parseBytes(trimmed.startsWith('+') ? trimmed.substring(1) : trimmed);
    return parsed == null ? const CalibrationInvalid() : CalibrationNumber(parsed);
  }

  static String remaining(AppLocalizations l10n, DateTime end, DateTime now) {
    final diff = end.difference(now);
    if (diff.inSeconds <= 0) return l10n.trafficWaitingReset;
    final totalMinutes = (diff.inSeconds / 60).ceil();
    final days = totalMinutes ~/ 1440;
    final hours = (totalMinutes % 1440) ~/ 60;
    final minutes = totalMinutes % 60;
    if (days > 0) return l10n.trafficRemainingDays(days, hours);
    return l10n.trafficRemainingHours(hours, minutes);
  }

  /// 今天（时区为 UTC 时取 UTC 日期，其余取本地日期）
  static YMD today(String timezone) {
    final zone = timezone.trim();
    final now = DateTime.now();
    return YMD.of(zone == 'UTC' || zone == 'Etc/UTC' ? now.toUtc() : now);
  }

  /// lastResetDateString：最近一次（含今天）每月 resetDay 日对应的日期，小月取月末
  static YMD lastResetDate(int resetDay, String timezone) {
    final t = today(timezone);
    final thisMonthDay = math.min(resetDay, YMD.daysInMonth(t.year, t.month));
    if (t.day >= thisMonthDay) return YMD(t.year, t.month, thisMonthDay);
    final previousMonth = t.month == 1 ? 12 : t.month - 1;
    final previousYear = t.month == 1 ? t.year - 1 : t.year;
    return YMD(previousYear, previousMonth, math.min(resetDay, YMD.daysInMonth(previousYear, previousMonth)));
  }
}
