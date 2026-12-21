import 'package:flutter_test/flutter_test.dart';
import 'package:komari/api/komari_client.dart';
import 'package:komari/api/komari_exception.dart';
import 'package:komari/models/metrics.dart';
import 'package:komari/models/node.dart';
import 'package:komari/native/alerts.dart';
import 'package:komari/util/dates.dart';
import 'package:komari/util/format.dart';

void main() {
  test('日期：9 位小数、时区偏移、Go 零值', () {
    final d = parseKomariDate('2026-12-21T10:00:00.123456789+08:00')!;
    expect(d.toUtc(), DateTime.utc(2026, 12, 21, 2, 0, 0, 123, 456));
    expect(parseKomariDate('0001-01-01T00:00:00Z'), isNull);
    expect(parseKomariDate(''), isNull);
    expect(parseKomariDate('2026-01-02T03:04:05Z')!.toUtc(), DateTime.utc(2026, 1, 2, 3, 4, 5));
  });

  test('面板地址补全', () {
    expect(KomariClient.normalizeBaseUrl('status.example.com/')!.toString(), 'https://status.example.com');
    expect(KomariClient.normalizeBaseUrl('http://10.0.0.1:25774')!.toString(), 'http://10.0.0.1:25774');
    expect(KomariClient.normalizeBaseUrl('  '), isNull);
  });

  test('session cookie 解析', () {
    expect(KomariClient.sessionToken(['session_token=abc123; Path=/; HttpOnly']), 'abc123');
    expect(KomariClient.sessionToken(['other=1']), isNull);
  });

  test('RPC 错误解码', () {
    expect(KomariClient.decodeRpc('{"jsonrpc":"2.0","id":1,"result":{"a":1}}'), {'a': 1});
    expect(
      () => KomariClient.decodeRpc('{"jsonrpc":"2.0","id":1,"error":{"code":-32041,"message":"denied"}}'),
      throwsA(predicate((e) => e.toString() == 'denied')),
    );
  });

  test('points_v1 与旧格式', () {
    final s = MetricSeries.fromJson({
      'metric_key': 'cpu.usage',
      'tags': {'task_id': 3},
      'points': [
        [1766300000000, 12.5, 4],
        [1766300060000, null, 0],
        {'time': '2026-12-21T10:00:00Z', 'value': 7},
      ],
    });
    expect(s.points.length, 3);
    expect(s.points.first.value, 12.5);
    expect(s.points[1].value, isNull);
    expect(s.validPoints.length, 2);
    expect(s.taskId, '3');
  });

  test('节点字段宽松解析', () {
    final n = Node({
      'uuid': 'u1',
      'name': '',
      'mem_total': '1024',
      'weight': 2.0,
      'tags': 'a;b, c',
      'version': 'rs-0.2.0',
    });
    expect(n.displayName, 'u1');
    expect(n.memTotal, 1024);
    expect(n.weight, 2);
    expect(n.tagList, ['a', 'b', 'c']);
    expect(n.isRustAgent, isTrue);
    final s = NodeStatus({'online': true, 'ram': 512, 'ram_total': 1024, 'net_total_up': 10, 'net_total_down': 30});
    expect(s.ramFraction, 0.5);
    expect(s.trafficUsed('max'), 30);
    expect(s.trafficUsed(null), 40);
  });

  test('格式化', () {
    expect(Format.bytes(1536), '1.5 KB');
    expect(Format.bytes(0), '0 B');
    expect(Format.uptime(90061), '1d 1h');
    expect(Format.percent(null), '–');
  });

  group('后台提醒去重', () {
    final now = DateTime(2026, 12, 21, 12);
    Node node(String uuid, {DateTime? expires, num? limit}) => Node({
      'uuid': uuid,
      'name': uuid,
      if (expires != null) 'expired_at': expires.toUtc().toIso8601String(),
      'traffic_limit': ?limit,
    });
    NodeStatus status(bool online, {num up = 0}) =>
        NodeStatus({'online': online, 'net_total_up': up, 'net_total_down': 0});

    test('首次不报离线，之后状态变化各报一次', () {
      final nodes = [node('a')];
      var (alerts, snap) = computeAlerts(
        previous: PollSnapshot(),
        nodes: nodes,
        status: {'a': status(true)},
        offline: true,
        expiry: true,
        traffic: true,
        now: now,
      );
      expect(alerts, isEmpty);
      (alerts, snap) = computeAlerts(
        previous: snap,
        nodes: nodes,
        status: {'a': status(false)},
        offline: true,
        expiry: true,
        traffic: true,
        now: now,
      );
      expect(alerts.single.kind, AlertKind.offline);
      (alerts, snap) = computeAlerts(
        previous: snap,
        nodes: nodes,
        status: {'a': status(false)},
        offline: true,
        expiry: true,
        traffic: true,
        now: now,
      );
      expect(alerts, isEmpty);
      (alerts, snap) = computeAlerts(
        previous: PollSnapshot.decode(snap.encode()),
        nodes: nodes,
        status: {'a': status(true)},
        offline: true,
        expiry: true,
        traffic: true,
        now: now,
      );
      expect(alerts.single.kind, AlertKind.online);
    });

    test('到期 3 天、1 天各一次', () {
      var snap = PollSnapshot(online: {'a': true});
      final n = [node('a', expires: now.add(const Duration(days: 2, hours: 12)))];
      var (alerts, next) = computeAlerts(
        previous: snap,
        nodes: n,
        status: {'a': status(true)},
        offline: true,
        expiry: true,
        traffic: true,
        now: now,
      );
      expect(alerts.single.kind, AlertKind.expiry);
      expect(alerts.single.value, 3);
      (alerts, next) = computeAlerts(
        previous: next,
        nodes: n,
        status: {'a': status(true)},
        offline: true,
        expiry: true,
        traffic: true,
        now: now,
      );
      expect(alerts, isEmpty);
      (alerts, next) = computeAlerts(
        previous: next,
        nodes: n,
        status: {'a': status(true)},
        offline: true,
        expiry: true,
        traffic: true,
        now: now.add(const Duration(days: 2)),
      );
      expect(alerts.single.value, 1);
    });

    test('流量 90%、100%，回落后可再次提醒', () {
      var snap = PollSnapshot(online: {'a': true});
      final n = [node('a', limit: 100)];
      var (alerts, next) = computeAlerts(
        previous: snap,
        nodes: n,
        status: {'a': status(true, up: 92)},
        offline: true,
        expiry: true,
        traffic: true,
        now: now,
      );
      expect(alerts.single.value, 92);
      (alerts, next) = computeAlerts(
        previous: next,
        nodes: n,
        status: {'a': status(true, up: 95)},
        offline: true,
        expiry: true,
        traffic: true,
        now: now,
      );
      expect(alerts, isEmpty);
      (alerts, next) = computeAlerts(
        previous: next,
        nodes: n,
        status: {'a': status(true, up: 101)},
        offline: true,
        expiry: true,
        traffic: true,
        now: now,
      );
      expect(alerts.single.value, 101);
      (alerts, next) = computeAlerts(
        previous: next,
        nodes: n,
        status: {'a': status(true, up: 5)},
        offline: true,
        expiry: true,
        traffic: true,
        now: now,
      );
      expect(alerts, isEmpty);
      (alerts, next) = computeAlerts(
        previous: next,
        nodes: n,
        status: {'a': status(true, up: 91)},
        offline: true,
        expiry: true,
        traffic: true,
        now: now,
      );
      expect(alerts.single.kind, AlertKind.traffic);
    });
  });

  test('a method the panel lacks reads as unsupported', () {
    expect(
      () => KomariClient.decodeRpc('{"jsonrpc":"2.0","id":1,"error":{"code":-32601,"message":"method not found"}}'),
      throwsA(isA<KomariException>()
          .having((e) => e.isUnsupported, 'isUnsupported', isTrue)
          .having((e) => e.toString(), 'text', KomariException.unsupportedText)),
    );
  });
}
