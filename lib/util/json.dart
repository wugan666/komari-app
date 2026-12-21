/// 宽松的 JSON 取值：主控字段可能缺失、为 null，或数字/字符串类型不固定。
double? asDouble(Object? v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v);
  if (v is bool) return v ? 1 : 0;
  return null;
}

int? asInt(Object? v) {
  if (v == null) return null;
  if (v is int) return v;
  if (v is num) return v.isFinite ? v.toInt() : null;
  if (v is String) return int.tryParse(v) ?? double.tryParse(v)?.toInt();
  if (v is bool) return v ? 1 : 0;
  return null;
}

String? asString(Object? v) {
  if (v == null) return null;
  if (v is String) return v;
  if (v is num) {
    if (v is int || (v.isFinite && v == v.roundToDouble() && v.abs() < 1e15)) {
      return v.toInt().toString();
    }
    return v.toString();
  }
  if (v is bool) return v ? 'true' : 'false';
  return null;
}

bool? asBool(Object? v) {
  if (v == null) return null;
  if (v is bool) return v;
  if (v is num) return v != 0;
  if (v is String) return v == 'true' || v == '1';
  return null;
}

Map<String, dynamic> asMap(Object? v) {
  if (v is Map<String, dynamic>) return v;
  if (v is Map) return v.map((key, value) => MapEntry(key.toString(), value));
  return const {};
}

List<dynamic> asList(Object? v) => v is List ? v : const [];
