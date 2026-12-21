import 'package:intl/intl.dart';

/// 数值显示：容量、速率、百分比、运行时长、延迟。
abstract final class Format {
  static const _units = ['B', 'KB', 'MB', 'GB', 'TB', 'PB'];

  static String bytes(num? value, {int digits = 1}) {
    if (value == null || !value.isFinite) return '–';
    var size = value.abs().toDouble();
    var index = 0;
    while (size >= 1024 && index < _units.length - 1) {
      size /= 1024;
      index++;
    }
    final sign = value < 0 ? '-' : '';
    if (index == 0) return '$sign${size.toInt()} B';
    return '$sign${size.toStringAsFixed(digits)} ${_units[index]}';
  }

  static String speed(num? value) => value == null ? '–' : '${bytes(value)}/s';

  /// value 是 0~100 的百分数
  static String percent(num? value, {int digits = 1}) {
    if (value == null || !value.isFinite) return '–';
    return '${value.toStringAsFixed(digits)}%';
  }

  /// value 是 0~1 的比例
  static String ratio(num? value, {int digits = 0}) {
    if (value == null || !value.isFinite) return '–';
    return '${(value * 100).toStringAsFixed(digits)}%';
  }

  static double fraction(num? used, num? total) {
    if (used == null || total == null || total <= 0) return 0;
    return (used / total).clamp(0, 1).toDouble();
  }

  static String number(num? value, {int digits = 2}) {
    if (value == null || !value.isFinite) return '–';
    return value.toStringAsFixed(digits);
  }

  static String count(num? value) => value == null ? '–' : value.round().toString();

  /// 运行时长：超过一天显示“天 小时”，否则“小时 分钟”。单位用英文缩写，所有语言通用。
  static String uptime(num? seconds) {
    if (seconds == null || seconds <= 0) return '–';
    final s = seconds.toInt();
    final days = s ~/ 86400;
    final hours = (s % 86400) ~/ 3600;
    final minutes = (s % 3600) ~/ 60;
    if (days > 0) return '${days}d ${hours}h';
    if (hours > 0) return '${hours}h ${minutes}m';
    return '${minutes}m';
  }

  static String latency(num? ms) {
    if (ms == null || !ms.isFinite || ms <= 0) return '–';
    return ms >= 100 ? '${ms.toStringAsFixed(0)} ms' : '${ms.toStringAsFixed(1)} ms';
  }

  static String dateTime(DateTime? date) {
    if (date == null) return '–';
    return DateFormat('yyyy-MM-dd HH:mm').format(date);
  }

  static String date(DateTime? date) {
    if (date == null) return '–';
    return DateFormat('yyyy-MM-dd').format(date);
  }
}
