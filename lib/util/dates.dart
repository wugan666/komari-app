/// 主控返回 RFC 3339 时间，秒的小数位可能多达 9 位，也可能带时区偏移；Go 的零值表示“没有”。
DateTime? parseKomariDate(Object? value) {
  if (value is! String) return null;
  var text = value.trim();
  if (text.isEmpty || text.startsWith('0001-01-01')) return null;
  final dot = text.indexOf('.');
  if (dot > 0) {
    var end = dot + 1;
    while (end < text.length && _isDigit(text.codeUnitAt(end))) {
      end++;
    }
    var fraction = text.substring(dot + 1, end);
    if (fraction.length > 6) fraction = fraction.substring(0, 6);
    text = '${text.substring(0, dot)}${fraction.isEmpty ? '' : '.$fraction'}${text.substring(end)}';
  }
  return DateTime.tryParse(text)?.toLocal();
}

bool _isDigit(int c) => c >= 48 && c <= 57;

String formatRfc3339(DateTime date) => date.toUtc().toIso8601String();
