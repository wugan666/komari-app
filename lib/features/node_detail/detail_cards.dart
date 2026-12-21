import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../flclash/dashboard/dashboard.dart';
import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../models/metrics.dart';
import '../../models/node.dart';
import '../../state/instances.dart';
import '../../state/nodes.dart';
import '../../util/format.dart';
import '../../widgets/dialogs.dart';
import '../dashboard/dashboard_cards.dart' show OverviewCard;
import '../dashboard/speed_history.dart';
import '../nodes/node_widgets.dart';
import 'history_chart.dart';
import 'node_metrics.dart';

const _medium = DashboardCardSize.medium;
const _large = DashboardCardSize.large;
const _wide = [_medium, _large];

DashboardCardSpec _chart({
  required String id,
  required String Function(BuildContext context) title,
  required Glyph glyph,
  required _ChartSpec Function(BuildContext context, NodeMetrics metrics, Node node) chart,
  DashboardCardSize defaultSize = _medium,
  String Function(BuildContext context)? description,
}) => DashboardCardSpec(
  id: id,
  title: title,
  description: description,
  glyph: glyph,
  sizes: _wide,
  defaultSize: defaultSize,
  builder: (context, size) => _ChartCard(title: title(context), glyph: glyph, chart: chart, large: size == _large),
);

String _percent(double value) => Format.percent(value, digits: 0);
String _bytes(double value) => Format.bytes(value, digits: 0);
String _count(double value) => Format.count(value);

/// The cards of a node's page, in the order its editor offers them.
final nodeDetailCards = <DashboardCardSpec>[
  DashboardCardSpec(
    id: 'usage',
    title: (context) => context.l10n.detailUsageCard,
    description: (context) => context.l10n.detailUsageCardDesc,
    glyph: AppGlyphs.cpu,
    sizes: _wide,
    defaultSize: _large,
    builder: (context, size) => UsageCard(size: size),
  ),
  DashboardCardSpec(
    id: 'speed',
    title: (context) => context.l10n.detailSpeedCard,
    description: (context) => context.l10n.detailSpeedCardDesc,
    glyph: AppGlyphs.speed,
    sizes: _wide,
    builder: (context, size) => NodeSpeedCard(size: size),
  ),
  DashboardCardSpec(
    id: 'live',
    title: (context) => context.l10n.detailLiveCard,
    description: (context) => context.l10n.detailLiveCardDesc,
    glyph: AppGlyphs.status,
    sizes: _wide,
    builder: (context, size) => LiveCard(size: size),
  ),
  _chart(
    id: 'cpuChart',
    title: (context) => context.l10n.detailChartCpu,
    glyph: AppGlyphs.cpu,
    chart: (context, metrics, node) => _ChartSpec(
      series: [
        HistorySeries(
          label: context.l10n.detailCpu,
          color: context.colorScheme.primary,
          points: metrics.points('cpu.usage'),
        ),
      ],
      format: _percent,
      yMax: 100,
    ),
  ),
  _chart(
    id: 'memoryChart',
    title: (context) => context.l10n.detailChartMemory,
    glyph: AppGlyphs.memory,
    chart: (context, metrics, node) => _ChartSpec(
      series: [
        HistorySeries(
          label: context.l10n.detailMemory,
          color: context.colorScheme.primary,
          points: metrics.points('memory.used'),
        ),
        if ((node.swapTotal ?? 0) > 0)
          HistorySeries(
            label: context.l10n.detailSwap,
            color: DashboardColors.of(context).series2,
            points: metrics.points('swap.used'),
          ),
      ],
      format: _bytes,
      yMax: node.memTotal,
    ),
  ),
  _chart(
    id: 'networkChart',
    title: (context) => context.l10n.detailChartNetwork,
    glyph: AppGlyphs.speed,
    chart: (context, metrics, node) => _ChartSpec(
      series: [
        HistorySeries(
          label: context.l10n.download,
          color: SpeedDirection.download.colorOf(context),
          points: metrics.points('net.in.rate'),
        ),
        HistorySeries(
          label: context.l10n.upload,
          color: SpeedDirection.upload.colorOf(context),
          points: metrics.points('net.out.rate'),
        ),
      ],
      format: (value) => Format.speed(value),
    ),
  ),
  _chart(
    id: 'loadChart',
    title: (context) => context.l10n.detailChartLoad,
    glyph: AppGlyphs.bolt,
    chart: (context, metrics, node) => _ChartSpec(
      series: [
        HistorySeries(label: context.l10n.detailLoad, color: _palette[4], points: metrics.points('load.average')),
      ],
      format: (value) => Format.number(value),
    ),
  ),
  _chart(
    id: 'connectionsChart',
    title: (context) => context.l10n.detailChartConnections,
    glyph: AppGlyphs.connections,
    chart: (context, metrics, node) => _ChartSpec(
      series: [
        HistorySeries(label: 'TCP', color: context.colorScheme.primary, points: metrics.points('connections.tcp')),
        HistorySeries(
          label: 'UDP',
          color: DashboardColors.of(context).series2,
          points: metrics.points('connections.udp'),
        ),
      ],
      format: _count,
    ),
  ),
  _chart(
    id: 'diskChart',
    title: (context) => context.l10n.detailChartDisk,
    glyph: AppGlyphs.resourceBox,
    chart: (context, metrics, node) => _ChartSpec(
      series: [HistorySeries(label: context.l10n.detailDisk, color: _palette[2], points: metrics.points('disk.used'))],
      format: _bytes,
      yMax: node.diskTotal,
    ),
  ),
  _chart(
    id: 'processChart',
    title: (context) => context.l10n.detailChartProcesses,
    glyph: AppGlyphs.appsList,
    chart: (context, metrics, node) => _ChartSpec(
      series: [
        HistorySeries(label: context.l10n.detailProcesses, color: _palette[5], points: metrics.points('process.count')),
      ],
      format: _count,
    ),
  ),
  _chart(
    id: 'gpuChart',
    title: (context) => context.l10n.detailChartGpu,
    glyph: AppGlyphs.devices,
    chart: (context, metrics, node) => _ChartSpec(
      series: [HistorySeries(label: context.l10n.detailGpu, color: _palette[6], points: metrics.points('gpu.usage'))],
      format: _percent,
      yMax: 100,
    ),
  ),
  _chart(
    id: 'gpuMemoryChart',
    title: (context) => context.l10n.detailChartGpuMemory,
    glyph: AppGlyphs.memory,
    chart: (context, metrics, node) {
      final totals = [
        for (final series in metrics.seriesOf('gpu.memory.total')) ?NodeMetrics.valuesOf(series).lastOrNull?.value,
      ];
      return _ChartSpec(
        series: _gpuLines(metrics, 'gpu.memory.used'),
        format: _bytes,
        yMax: totals.isEmpty ? null : totals.reduce(math.max),
      );
    },
  ),
  _chart(
    id: 'temperatureChart',
    title: (context) => context.l10n.detailChartTemperature,
    glyph: AppGlyphs.sun,
    chart: (context, metrics, node) => _ChartSpec(
      series: [
        // Panels that keep the system's own temperature name it plainly.
        if (metrics.hasData('temperature'))
          HistorySeries(
            label: context.l10n.detailTemperatureSystem,
            color: _palette[3],
            points: metrics.points('temperature'),
          ),
        ..._gpuLines(metrics, 'gpu.temperature', offset: 4),
      ],
      format: (value) => [value.round(), '°C'].join(' '),
    ),
  ),
  _chart(
    id: 'pingChart',
    title: (context) => context.l10n.detailChartPing,
    description: (context) => context.l10n.detailChartPingDesc,
    glyph: AppGlyphs.radar,
    defaultSize: _large,
    chart: (context, metrics, node) => _ChartSpec(
      series: [
        for (final (index, series) in metrics.pingSeries.indexed)
          HistorySeries(
            label: metrics.pingName(series.taskId),
            id: series.taskId,
            color: _palette[index % _palette.length],
            points: [
              for (final point in series.points)
                if ((point.value ?? 0) > 0) point,
            ],
          ),
      ],
      format: (value) => Format.latency(value),
      height: 200,
    ),
  ),
  DashboardCardSpec(
    id: 'pingTable',
    title: (context) => context.l10n.detailPingStats,
    glyph: AppGlyphs.target,
    sizes: _wide,
    defaultSize: _large,
    builder: (context, size) => const PingStatsCard(),
  ),
  DashboardCardSpec(
    id: 'info',
    title: (context) => context.l10n.detailSystemInfo,
    glyph: AppGlyphs.info,
    sizes: _wide,
    defaultSize: _large,
    builder: (context, size) => const SystemInfoCard(),
  ),
];

const nodeDetailDefaults = <DashboardSlot>[
  DashboardSlot('usage', _large),
  DashboardSlot('speed', _medium),
  DashboardSlot('live', _medium),
  DashboardSlot('info', _large),
  DashboardSlot('cpuChart', _medium),
  DashboardSlot('memoryChart', _medium),
  DashboardSlot('networkChart', _medium),
  DashboardSlot('loadChart', _medium),
  DashboardSlot('connectionsChart', _medium),
  DashboardSlot('diskChart', _medium),
  DashboardSlot('pingChart', _large),
  DashboardSlot('pingTable', _large),
];

/// Moves the system information card of a saved node layout from the end,
/// where it used to sit by default, to just below the live figures, once.
void migrateNodeDetailLayout(SharedPreferences prefs) {
  const done = 'dashboard.layout.node.infoAfterLive';
  if (prefs.getBool(done) ?? false) return;
  unawaited(prefs.setBool(done, true));
  final key = DashboardLayoutStore.keyOf('node');
  final raw = prefs.getString(key);
  if (raw == null) return;
  try {
    final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    final ids = [for (final slot in list) slot['id']];
    final live = ids.indexOf('live');
    if (ids.isEmpty || ids.last != 'info' || live < 0) return;
    list.insert(live + 1, list.removeLast());
    unawaited(prefs.setString(key, jsonEncode(list)));
  } catch (_) {}
}

/// One line per GPU for [key], named by its device, leaving out devices that
/// reported nothing but zero.
List<HistorySeries> _gpuLines(NodeMetrics metrics, String key, {int offset = 0}) {
  final all = metrics.seriesOf(key);
  return [
    for (final (index, series) in all.indexed)
      if (NodeMetrics.valuesOf(series) case final points when points.any((point) => point.value != 0))
        HistorySeries(
          label: _deviceName(series, index, all.length),
          id: series.tags['device_index'] ?? '$index',
          color: _palette[(index + offset) % _palette.length],
          points: points,
        ),
  ];
}

String _deviceName(MetricSeries series, int index, int count) {
  final number = series.tags['device_index'] ?? '$index';
  final name = series.tags['device_name']?.trim() ?? '';
  if (name.isEmpty) return ['GPU', number].join(' ');
  return count > 1 ? [name, '#$number'].join(' ') : name;
}

/// Colors for lines that have no meaning of their own, such as ping tasks.
const _palette = [
  Color(0xFF0A84FF),
  Color(0xFFFF9F0A),
  Color(0xFF30D158),
  Color(0xFFFF453A),
  Color(0xFFBF5AF2),
  Color(0xFF64D2FF),
  Color(0xFFFF375F),
  Color(0xFFFFD60A),
  Color(0xFF5E5CE6),
  Color(0xFFAC8E68),
];

Node? _nodeOf(WidgetRef ref, String uuid) => ref.watch(nodesProvider.select((state) => state.node(uuid)));

NodeStatus? _statusOf(WidgetRef ref, String uuid) => ref.watch(nodesProvider.select((state) => state.statusOf(uuid)));

/// Rings for the CPU, memory, disk, swap and GPU in use.
class UsageCard extends ConsumerWidget {
  const UsageCard({super.key, required this.size});

  final DashboardCardSize size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final uuid = NodeDetailScope.of(context).uuid;
    final node = _nodeOf(ref, uuid);
    final status = _statusOf(ref, uuid);
    if (node == null) return const SizedBox.shrink();
    final online = status?.online ?? false;
    String usedOf(double? used, double? total, {int digits = 1}) =>
        [Format.bytes(used, digits: digits), Format.bytes(total, digits: 0)].join(' / ');
    final cores = node.cpuCores;
    final gpu = status?.gpu;
    final items = [
      (l10n.detailCpu, online ? status!.cpuFraction : 0.0, cores == null ? null : l10n.detailCores(cores)),
      (l10n.detailMemory, online ? status!.ramFraction : 0.0, usedOf(status?.ram, status?.ramTotal ?? node.memTotal)),
      (
        l10n.detailDisk,
        online ? status!.diskFraction : 0.0,
        usedOf(status?.disk, status?.diskTotal ?? node.diskTotal, digits: 0),
      ),
      if ((status?.swapTotal ?? node.swapTotal ?? 0) > 0)
        (
          l10n.detailSwap,
          online ? status!.swapFraction : 0.0,
          usedOf(status?.swap, status?.swapTotal ?? node.swapTotal),
        ),
      if (gpu != null && (node.gpuName ?? '').isNotEmpty && node.gpuName != 'None')
        (l10n.detailGpu, online ? (gpu / 100).clamp(0.0, 1.0) : 0.0, Format.percent(gpu, digits: 0)),
    ];
    final ring = size == _large ? 92.0 : 76.0;
    return OverviewCard(
      glyph: AppGlyphs.cpu,
      title: l10n.detailUsageCard,
      trailing: [
        if (status?.load case final load?)
          Text([l10n.detailLoad, Format.number(load)].join(' '), style: DashboardText.label(context)),
      ],
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (label, value, caption) in items)
            Flexible(
              child: UsageRing(value: value, label: label, caption: caption, size: ring),
            ),
        ],
      ),
    );
  }
}

/// The node's speed both ways over the time the page has been open.
class NodeSpeedCard extends ConsumerWidget {
  const NodeSpeedCard({super.key, required this.size});

  final DashboardCardSize size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scope = NodeDetailScope.of(context);
    final status = _statusOf(ref, scope.uuid);
    final large = size == _large;
    return OverviewCard(
      glyph: AppGlyphs.speed,
      title: context.l10n.detailSpeedCard,
      child: ValueListenableBuilder<SpeedHistory>(
        valueListenable: scope.speed,
        builder: (context, history, _) => Row(
          spacing: 10,
          children: [
            for (final direction in SpeedDirection.values)
              Expanded(
                child: SpeedTile(
                  direction: direction,
                  history: history,
                  compact: !large && DashboardDensityScope.of(context).isDesktop,
                  total: direction == SpeedDirection.upload ? status?.netTotalUp : status?.netTotalDown,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Figures of the moment, each on a block of its own.
class LiveCard extends ConsumerWidget {
  const LiveCard({super.key, required this.size});

  final DashboardCardSize size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = DashboardColors.of(context);
    final uuid = NodeDetailScope.of(context).uuid;
    final node = _nodeOf(ref, uuid);
    final status = _statusOf(ref, uuid);
    if (node == null) return const SizedBox.shrink();
    final temp = status?.temp;
    final quota = (node.trafficLimit ?? 0) > 0 && status != null ? trafficFractionOf(node, status) : null;
    final tiles = <(Glyph, String, String, Color?)>[
      (AppGlyphs.arrowUp, l10n.upload, Format.speed(status?.netOut), SpeedDirection.upload.colorOf(context)),
      (AppGlyphs.arrowDown, l10n.download, Format.speed(status?.netIn), SpeedDirection.download.colorOf(context)),
      (
        AppGlyphs.bolt,
        l10n.detailLoad,
        [status?.load, status?.load5, status?.load15].map((value) => Format.number(value)).join(' / '),
        null,
      ),
      (AppGlyphs.appsList, l10n.detailProcesses, Format.count(status?.process), null),
      (
        AppGlyphs.connections,
        l10n.detailConnections,
        [Format.count(status?.connections), Format.count(status?.connectionsUdp)].join(' / '),
        null,
      ),
      if (temp != null && temp > 0)
        (AppGlyphs.sun, l10n.detailTemperature, [temp.round(), '°C'].join(' '), temp >= 80 ? colors.error : null),
      (AppGlyphs.clock, l10n.detailUptime, Format.uptime(status?.uptime), null),
      (AppGlyphs.upload, l10n.detailTotalUp, Format.bytes(status?.netTotalUp), null),
      (AppGlyphs.cloudDownload, l10n.detailTotalDown, Format.bytes(status?.netTotalDown), null),
      if (quota != null)
        (AppGlyphs.dataUsage, l10n.detailQuota, quotaText(node, status, digits: 1), quota > 0.9 ? colors.error : null),
    ];
    return OverviewCard(
      glyph: AppGlyphs.status,
      title: l10n.detailLiveCard,
      child: LayoutBuilder(
        builder: (context, constraints) {
          const gap = 8.0;
          final width = constraints.maxWidth;
          final columns = (width / 150).floor().clamp(2, 6);
          final tile = (width - gap * (columns - 1)) / columns;
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final (glyph, label, value, color) in tiles)
                SizedBox(
                  width: tile,
                  child: _LiveTile(glyph: glyph, label: label, value: value, color: color),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _LiveTile extends StatelessWidget {
  const _LiveTile({required this.glyph, required this.label, required this.value, this.color});

  final Glyph glyph;
  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final style = DashboardText.label(context);
    return DashboardBlock(
      radius: DashboardCorner.badge,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          Row(
            spacing: 4,
            children: [
              GlyphIcon(glyph, size: 13, color: color ?? style.color),
              Expanded(
                child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
              ),
            ],
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              value,
              maxLines: 1,
              style: DashboardText.figure(context, AppTextStyle.subheadline, color: color),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChartSpec {
  const _ChartSpec({required this.series, required this.format, this.yMax, this.height = 150});

  final List<HistorySeries> series;
  final String Function(double value) format;
  final double? yMax;
  final double height;
}

/// One history chart of the node over the page's range.
class _ChartCard extends ConsumerWidget {
  const _ChartCard({required this.title, required this.glyph, required this.chart, required this.large});

  final String title;
  final Glyph glyph;
  final _ChartSpec Function(BuildContext context, NodeMetrics metrics, Node node) chart;
  final bool large;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scope = NodeDetailScope.of(context);
    final node = _nodeOf(ref, scope.uuid);
    if (node == null) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: scope.metrics,
      builder: (context, _) {
        final metrics = scope.metrics;
        final spec = chart(context, metrics, node);
        final height = large ? spec.height * 1.3 : spec.height;
        final latest = spec.series.length == 1 ? spec.series.first.points.lastOrNull?.value : null;
        return OverviewCard(
          glyph: glyph,
          title: title,
          trailing: [if (latest != null) Text(spec.format(latest), style: DashboardText.label(context))],
          child: !metrics.loaded
              ? SizedBox(
                  height: height,
                  child: const Center(child: ActivityIndicator()),
                )
              : HistoryChart(series: spec.series, format: spec.format, yMax: spec.yMax, height: height),
        );
      },
    );
  }
}

/// The ping tasks' figures over the page's range, as the Swift table has
/// them, with the median and the extremes once the card is large.
class PingStatsCard extends ConsumerWidget {
  const PingStatsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final scope = NodeDetailScope.of(context);
    return ListenableBuilder(
      listenable: scope.metrics,
      builder: (context, _) {
        final stats = scope.metrics.pingStats;
        final colors = DashboardColors.of(context);
        final head = AppTextStyle.caption2
            .of(context, emphasized: true)
            .copyWith(color: context.colorScheme.onSurfaceVariant);
        final cell = AppTextStyle.footnote.of(context).toTabular;
        Widget body;
        if (stats.isEmpty) {
          body = Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(l10n.detailNoData, style: DashboardText.label(context)),
          );
        } else {
          body = LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 560;
              Widget number(String text, TextStyle style, {Color? color}) => SizedBox(
                width: 60,
                child: Text(
                  text,
                  maxLines: 1,
                  textAlign: TextAlign.end,
                  style: color == null ? style : style.copyWith(color: color),
                ),
              );
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Expanded(child: Text(l10n.detailTarget, style: head)),
                        number(l10n.detailLatest, head),
                        number(l10n.detailAvg, head),
                        if (wide) number('P50', head),
                        number('P99', head),
                        if (wide) number(l10n.detailMin, head),
                        if (wide) number(l10n.detailMax, head),
                        number(l10n.detailLoss, head),
                      ],
                    ),
                  ),
                  for (final stat in stats) ...[
                    Container(height: 0.5, color: colors.track),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              stat.name ?? stat.taskId ?? '?',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: cell,
                            ),
                          ),
                          number(Format.latency(stat.latest), cell),
                          number(Format.latency(stat.avg), cell),
                          if (wide) number(Format.latency(stat.p50), cell),
                          number(Format.latency(stat.p99), cell),
                          if (wide) number(Format.latency(stat.min), cell),
                          if (wide) number(Format.latency(stat.max), cell),
                          number(
                            Format.percent(stat.loss, digits: 1),
                            cell,
                            color: (stat.loss ?? 0) > 5 ? colors.error : null,
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              );
            },
          );
        }
        return OverviewCard(glyph: AppGlyphs.target, title: l10n.detailPingStats, child: body);
      },
    );
  }
}

String? _cycleText(BuildContext context, int? cycle) {
  final l10n = context.l10n;
  return switch (cycle) {
    null || 0 => null,
    < 0 => l10n.detailCycleOneTime,
    >= 28 && <= 31 => l10n.detailCycleMonthly,
    >= 89 && <= 93 => l10n.detailCycleQuarterly,
    >= 180 && <= 186 => l10n.detailCycleSemiannually,
    >= 364 && <= 366 => l10n.detailCycleAnnually,
    >= 728 && <= 732 => l10n.detailCycleBiennially,
    >= 1093 && <= 1097 => l10n.detailCycleTriennially,
    >= 1824 && <= 1827 => l10n.detailCycleQuinquennially,
    final days => l10n.detailCycleDays(days),
  };
}

String? _priceText(BuildContext context, Node node) {
  final price = node.price;
  if (price == null || price == 0) return null;
  if (price < 0) return context.l10n.detailFree;
  return [node.currency ?? '', Format.number(price)].join();
}

String? _nonEmpty(String? text) => text == null || text.trim().isEmpty ? null : text.trim();

/// What the node is and what it costs, a long press copying a value.
class SystemInfoCard extends ConsumerWidget {
  const SystemInfoCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final uuid = NodeDetailScope.of(context).uuid;
    final node = _nodeOf(ref, uuid);
    final status = _statusOf(ref, uuid);
    if (node == null) return const SizedBox.shrink();
    final admin = ref.watch(clientProvider)?.isAdmin ?? false;
    final cores = node.cpuCores;
    final cpu = _nonEmpty(node.cpuName);
    final gpu = _nonEmpty(node.gpuName);
    final version = _nonEmpty(node.version);
    final days = node.daysLeft;
    final cycle = _cycleText(context, node.billingCycle);
    final tags = NodeTag.of(node).map((tag) => tag.label).join(', ');
    final rows = <(String, String?)>[
      (l10n.detailCpu, cpu == null || cores == null ? cpu : [cpu, cores].join(' × ')),
      (l10n.detailArch, _nonEmpty(node.arch)),
      (l10n.detailVirtualization, _nonEmpty(node.virtualization)),
      (l10n.detailOs, _nonEmpty(node.os)),
      (l10n.detailKernel, _nonEmpty(node.kernelVersion)),
      if (gpu != null && gpu != 'None') (l10n.detailGpu, gpu),
      (l10n.detailMemory, Format.bytes(node.memTotal)),
      if ((node.swapTotal ?? 0) > 0) (l10n.detailSwap, Format.bytes(node.swapTotal)),
      (l10n.detailDisk, Format.bytes(node.diskTotal)),
      (l10n.detailAgent, version == null || !node.isRustAgent ? version : [version, '(Rust)'].join(' ')),
      if (admin) ('IPv4', _nonEmpty(node.ipv4)),
      if (admin) ('IPv6', _nonEmpty(node.ipv6)),
      (l10n.detailPrice, _priceText(context, node)),
      (
        l10n.detailBillingCycle,
        cycle == null || node.autoRenewal != true ? cycle : [cycle, l10n.detailAutoRenewal].join(' · '),
      ),
      if (days != null)
        (l10n.detailExpires, [Format.date(node.expiredAt), days < 0 ? l10n.expired : l10n.daysLeft(days)].join(' · ')),
      (l10n.detailGroup, _nonEmpty(node.group)),
      (l10n.detailTags, _nonEmpty(tags)),
      (l10n.detailNote, _nonEmpty(node.publicRemark)),
      if (admin) (l10n.detailPrivateNote, _nonEmpty(node.remark)),
      (l10n.detailLastReport, Format.dateTime(status?.time ?? node.lastSeenAt)),
    ];
    final shown = [
      for (final (label, value) in rows)
        if (value != null && value.isNotEmpty) (label, value),
    ];
    return OverviewCard(
      glyph: AppGlyphs.info,
      title: l10n.detailSystemInfo,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth >= 720 ? 2 : 1;
          final perColumn = (shown.length / columns).ceil();
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 24,
            children: [
              for (var c = 0; c < columns; c++)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (label, value) in shown.skip(c * perColumn).take(perColumn))
                        _InfoRow(label: label, value: value),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final style = AppTextStyle.footnote.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onLongPress: () => Dialogs.copy(value),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            SizedBox(
              width: 96,
              child: Text(label, style: style.copyWith(color: context.colorScheme.onSurfaceVariant)),
            ),
            Expanded(child: Text(value, style: style)),
          ],
        ),
      ),
    );
  }
}

/// Which metric range each segment of the control stands for; a custom
/// range has a button of its own.
List<(MetricRange, String)> metricRangeSegments(BuildContext context) {
  final l10n = context.l10n;
  return [
    (MetricRange.minute10, l10n.detailRange10m),
    (MetricRange.hour1, l10n.detailRange1h),
    (MetricRange.hour6, l10n.detailRange6h),
    (MetricRange.day1, l10n.detailRange24h),
    (MetricRange.day7, l10n.detailRange7d),
    (MetricRange.day30, l10n.detailRange30d),
  ];
}

/// What the aggregation selector calls [aggregation].
String metricAggregationLabel(BuildContext context, MetricAggregation aggregation) {
  final l10n = context.l10n;
  return switch (aggregation) {
    MetricAggregation.avg => l10n.detailAvg,
    MetricAggregation.min => l10n.detailMin,
    MetricAggregation.max => l10n.detailMax,
    MetricAggregation.p50 => 'P50',
    MetricAggregation.p95 => 'P95',
    MetricAggregation.p99 => 'P99',
  };
}
