// ignore_for_file: avoid_print
// 冒烟测试：用 API 层对面板发只读的公开调用。用法：dart run tool/smoke.dart https://panel.example.com
import 'package:komari/api/komari_client.dart';
import 'package:komari/models/instance.dart';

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
  final series = await client.queryMetrics(uuid: n.uuid, keys: ['cpu.usage', 'net.in.rate'], hours: 1, maxPoints: 60);
  for (final x in series) {
    print(
      'metric ${x.key}: ${x.points.length} points, ${x.validPoints.length} valid, last=${x.validPoints.isEmpty ? null : x.validPoints.last.value}',
    );
  }
  final ping = await client.pingStats(uuid: n.uuid, hours: 1);
  print(
    'ping tasks: ${ping.length}${ping.isEmpty ? '' : ', first=${ping.first.name} avg=${ping.first.avg} loss=${ping.first.loss}'}',
  );
  final info = await client.call('common:getPublicInfo');
  print('site: ${(info as Map)['sitename']}');
}
