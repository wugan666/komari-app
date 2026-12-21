// ignore_for_file: avoid_print
// 冒烟测试：用 API 层对面板发只读的公开调用。用法：dart run tool/smoke.dart https://panel.example.com
import 'package:komari/api/komari_client.dart';
import 'package:komari/models/instance.dart';
import 'package:komari/models/metrics.dart';
import 'package:komari/util/json.dart';

Future<void> main(List<String> args) async {
  final client = KomariClient(
    instance: Instance(id: 'smoke', name: '', baseUrl: args.first, authMode: AuthMode.guest),
  );
  final nodes = await client.nodes();
  final status = await client.latestStatus();
  print('nodes: ${nodes.length}, online: ${status.values.where((s) => s.online).length}');
  final n = nodes.first;
  final s = status[n.uuid];
  print(
    'first: ${n.region} ${n.displayName} os=${n.os} cpu=${s?.cpu} ram=${s?.ramFraction.toStringAsFixed(2)} up=${s?.netOut} expires=${n.expiredAt}',
  );
  final query = asMap(
    await client.call('public:queryMetrics', {
      'metric_keys': ['cpu.usage', 'net.in.rate'],
      'entity_id': n.uuid,
      'hours': 1,
      'max_points': 60,
      'fill_empty': true,
    }),
  );
  final series = [for (final s in asList(query['series'])) MetricSeries.fromJson(asMap(s))];
  for (final x in series) {
    print(
      'metric ${x.key}: ${x.points.length} points, ${x.validPoints.length} valid, last=${x.validPoints.isEmpty ? null : x.validPoints.last.value}',
    );
  }
  final stats = asMap(await client.call('public:getPingMetricStats', {'entity_id': n.uuid, 'hours': 1}));
  final ping = [for (final s in asList(stats['stats'])) PingMetricStat(asMap(s))];
  print(
    'ping tasks: ${ping.length}${ping.isEmpty ? '' : ', first=${ping.first.name} avg=${ping.first.avg} loss=${ping.first.loss}'}',
  );
  final info = await client.call('common:getPublicInfo');
  print('site: ${(info as Map)['sitename']}');
}
