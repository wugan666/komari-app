import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/navigation.dart';
import '../../flclash/dashboard/dashboard.dart';
import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../models/node.dart';
import '../../state/nodes.dart';
import '../../util/format.dart';
import '../node_detail/node_detail_page.dart';
import '../nodes/node_list_model.dart';
import '../nodes/node_widgets.dart';
import '../nodes/nodes_page.dart';
import 'speed_history.dart';

const _small = DashboardCardSize.small;
const _medium = DashboardCardSize.medium;
const _large = DashboardCardSize.large;

/// The cards of the overview, in the order its editor offers them.
final overviewCards = <DashboardCardSpec>[
  DashboardCardSpec(
    id: 'online',
    title: (context) => context.l10n.dashCardOnline,
    description: (context) => context.l10n.dashCardOnlineDesc,
    glyph: AppGlyphs.status,
    sizes: const [_small, _medium],
    defaultSize: _small,
    builder: (context, size) => OnlineCard(size: size),
  ),
  DashboardCardSpec(
    id: 'traffic',
    title: (context) => context.l10n.dashCardTraffic,
    description: (context) => context.l10n.dashCardTrafficDesc,
    glyph: AppGlyphs.dataUsage,
    sizes: const [_small, _medium],
    defaultSize: _small,
    builder: (context, size) => TrafficCard(size: size),
  ),
  DashboardCardSpec(
    id: 'speed',
    title: (context) => context.l10n.dashCardSpeed,
    description: (context) => context.l10n.dashCardSpeedDesc,
    glyph: AppGlyphs.speed,
    builder: (context, size) => SpeedCard(size: size),
  ),
  DashboardCardSpec(
    id: 'resources',
    title: (context) => context.l10n.dashCardResources,
    description: (context) => context.l10n.dashCardResourcesDesc,
    glyph: AppGlyphs.cpu,
    builder: (context, size) => ResourcesCard(size: size),
  ),
  DashboardCardSpec(
    id: 'offline',
    title: (context) => context.l10n.dashCardOffline,
    glyph: AppGlyphs.wifiOff,
    sizes: const [_medium, _large],
    builder: (context, size) => OfflineCard(size: size),
  ),
  DashboardCardSpec(
    id: 'expiring',
    title: (context) => context.l10n.dashCardExpiring,
    description: (context) => context.l10n.dashCardExpiringDesc,
    glyph: AppGlyphs.clock,
    sizes: const [_medium, _large],
    builder: (context, size) => ExpiringCard(size: size),
  ),
  DashboardCardSpec(
    id: 'trafficAlert',
    title: (context) => context.l10n.dashCardTrafficAlert,
    description: (context) => context.l10n.dashCardTrafficAlertDesc,
    glyph: AppGlyphs.warning,
    sizes: const [_medium, _large],
    builder: (context, size) => TrafficAlertCard(size: size),
  ),
  DashboardCardSpec(
    id: 'regions',
    title: (context) => context.l10n.dashCardRegions,
    glyph: AppGlyphs.language,
    sizes: const [_medium, _large],
    builder: (context, size) => RegionsCard(size: size),
  ),
  DashboardCardSpec(
    id: 'groups',
    title: (context) => context.l10n.dashCardGroups,
    glyph: AppGlyphs.layers,
    sizes: const [_medium, _large],
    builder: (context, size) => GroupsCard(size: size),
  ),
  DashboardCardSpec(
    id: 'topCpu',
    title: (context) => context.l10n.dashCardTopCpu,
    description: (context) => context.l10n.dashCardTopCpuDesc,
    glyph: AppGlyphs.bolt,
    sizes: const [_medium, _large],
    builder: (context, size) => TopCpuCard(size: size),
  ),
];

const overviewDefaults = <DashboardSlot>[
  DashboardSlot('online', _small),
  DashboardSlot('traffic', _small),
  DashboardSlot('speed', _medium),
  DashboardSlot('resources', _medium),
  DashboardSlot('offline', _medium),
  DashboardSlot('expiring', _medium),
  DashboardSlot('trafficAlert', _medium),
  DashboardSlot('regions', _medium),
  DashboardSlot('groups', _medium),
];

void _openNodes(
  BuildContext context, {
  String? group,
  String? region,
  NodeStatusFilter? status,
}) =>
    pushPage(context, NodesPage(group: group, region: region, status: status));

void _openNode(BuildContext context, Node node) =>
    pushPage(context, NodeDetailPage(uuid: node.uuid));

/// A dashboard card with FlClash's header over [child].
class OverviewCard extends StatelessWidget {
  const OverviewCard({
    super.key,
    required this.glyph,
    required this.title,
    this.glyphColor,
    this.trailing = const [],
    this.onTap,
    this.padding,
    required this.child,
  });

  final Glyph glyph;
  final Color? glyphColor;
  final String title;
  final List<Widget> trailing;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      onTap: onTap,
      padding: padding,
      semanticLabel: title,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DashboardCardHeader(
            glyph: glyph,
            glyphColor: glyphColor,
            title: title,
            trailing: trailing,
            chevron: onTap != null,
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

/// A row of a node list inside a card.
class NodeListRow extends StatelessWidget {
  const NodeListRow({
    super.key,
    required this.node,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  final Node node;
  final Widget? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final subtitle = this.subtitle;
    final trailing = this.trailing;
    return PressSurface(
      fill: Colors.transparent,
      shape: AppShape.all(DashboardCorner.tableHeader),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
      onPressed: onTap,
      child: Row(
        spacing: 10,
        children: [
          RegionFlag(node.region, size: 18),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 4,
              children: [
                Text(
                  node.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DashboardText.rowTitle(context),
                ),
                ?subtitle,
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Up to [limit] rows, then how many more there are.
class _RowList extends StatelessWidget {
  const _RowList({required this.rows, required this.limit});

  final List<Widget> rows;
  final int limit;

  @override
  Widget build(BuildContext context) {
    final rest = rows.length - limit;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...rows.take(limit),
        if (rest > 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 6, 6, 0),
            child: Text(
              context.l10n.dashMore(rest),
              style: DashboardText.label(context),
            ),
          ),
      ],
    );
  }
}

/// A calm line where a list has nothing in it.
class _AllClear extends StatelessWidget {
  const _AllClear(this.text, {this.ok = true});

  final String text;
  final bool ok;

  @override
  Widget build(BuildContext context) {
    final colors = DashboardColors.of(context);
    final color = ok ? colors.ok : context.colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        spacing: 8,
        children: [
          GlyphIcon(
            ok ? AppGlyphs.checkCircle : AppGlyphs.info,
            size: 18,
            color: color,
          ),
          Expanded(
            child: Text(
              text,
              style: AppTextStyle.subheadline
                  .of(context)
                  .copyWith(color: context.colorScheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}

class _Ring extends StatelessWidget {
  const _Ring({required this.value, required this.color, required this.size});

  final double value;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: value.isFinite ? value.clamp(0.0, 1.0) : 0.0),
        duration: context.motionDuration(commonDuration),
        curve: Easing.standard,
        builder: (context, shown, _) => CustomPaint(
          painter: PercentRingPainter(
            value: shown,
            on: color,
            off: DashboardColors.of(context).track,
            strokeScale: 1.12,
          ),
        ),
      ),
    );
  }
}

class OnlineCard extends ConsumerWidget {
  const OnlineCard({super.key, required this.size});

  final DashboardCardSize size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final state = ref.watch(nodesProvider);
    final colors = DashboardColors.of(context);
    final total = state.nodes.length;
    final online = state.onlineCount;
    final offline = total - online;
    final fraction = total == 0 ? 0.0 : online / total;
    final chip = offline == 0
        ? DashboardChip(
            label: l10n.dashAllOnline,
            tone: DashboardChipTone.ok,
            dot: true,
          )
        : DashboardChip(
            label: l10n.dashOfflineCount(offline),
            tone: DashboardChipTone.error,
            dot: true,
          );
    final small = size == DashboardCardSize.small;
    return OverviewCard(
      glyph: AppGlyphs.status,
      glyphColor: colors.ok,
      title: l10n.dashCardOnline,
      onTap: () => _openNodes(context),
      child: Row(
        spacing: 12,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [
                DashboardFigure(
                  value: '$online',
                  unit: '/ $total',
                  style: small ? AppTextStyle.title1 : AppTextStyle.largeTitle,
                  unitStyle: AppTextStyle.subheadline,
                ),
                chip,
                if (!small)
                  Text(
                    l10n.dashNodesCount(total),
                    style: DashboardText.label(context),
                  ),
              ],
            ),
          ),
          _Ring(value: fraction, color: colors.ok, size: small ? 48 : 84),
        ],
      ),
    );
  }
}

class TrafficCard extends ConsumerWidget {
  const TrafficCard({super.key, required this.size});

  final DashboardCardSize size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final state = ref.watch(nodesProvider);
    final up = state.totalTrafficUp;
    final down = state.totalTrafficDown;
    final (value, unit) = splitBytes(up + down);
    Widget line(SpeedDirection direction, double bytes) => Row(
      spacing: 4,
      children: [
        GlyphIcon(
          direction.glyph,
          size: 14,
          color: direction.glyphColorOf(context),
        ),
        Expanded(
          child: Text(
            Format.bytes(bytes),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: DashboardText.label(context),
          ),
        ),
      ],
    );
    if (size == DashboardCardSize.small) {
      return OverviewCard(
        glyph: AppGlyphs.dataUsage,
        title: l10n.dashCardTraffic,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            DashboardFigure(
              value: value,
              unit: unit,
              style: AppTextStyle.title1,
              unitStyle: AppTextStyle.subheadline,
            ),
            line(SpeedDirection.upload, up),
            line(SpeedDirection.download, down),
          ],
        ),
      );
    }
    final colors = DashboardColors.of(context);
    Widget block(String label, double bytes, SpeedDirection direction) {
      final (value, unit) = splitBytes(bytes);
      return Expanded(
        child: DashboardBlock(
          radius: DashboardCorner.mobileBlock,
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Row(
                spacing: 4,
                children: [
                  GlyphIcon(
                    direction.glyph,
                    size: 16,
                    color: direction.glyphColorOf(context),
                  ),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DashboardText.cardTitle(context),
                    ),
                  ),
                ],
              ),
              DashboardFigure(value: value, unit: unit),
            ],
          ),
        ),
      );
    }

    return OverviewCard(
      glyph: AppGlyphs.dataUsage,
      title: l10n.dashCardTraffic,
      trailing: [
        Text(Format.bytes(up + down), style: DashboardText.label(context)),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            spacing: 10,
            children: [
              block(l10n.dashTotalUp, up, SpeedDirection.upload),
              block(l10n.dashTotalDown, down, SpeedDirection.download),
            ],
          ),
          ProportionBar(
            segments: [
              (value: (up / 1024).round(), color: colors.series2),
              (
                value: (down / 1024).round(),
                color: context.colorScheme.primary,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class SpeedCard extends ConsumerWidget {
  const SpeedCard({super.key, required this.size});

  final DashboardCardSize size;

  static const _chartHeight = 56.0;
  static const _bleed = 3.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final history = ref.watch(speedHistoryProvider);
    if (size == DashboardCardSize.small) {
      final density = DashboardDensityScope.of(context);
      Widget line(SpeedDirection direction) {
        final (value, unit) = splitBytes(
          direction == SpeedDirection.upload
              ? history.latestUp
              : history.latestDown,
        );
        return Row(
          spacing: 4,
          children: [
            GlyphIcon(
              direction.glyph,
              size: 16,
              color: direction.glyphColorOf(context),
            ),
            Expanded(
              child: DashboardFigure(
                value: value,
                unit: '$unit/s',
                style: AppTextStyle.title3,
              ),
            ),
          ],
        );
      }

      return DashboardCard(
        padding: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        semanticLabel: l10n.dashCardSpeed,
        child: Stack(
          children: [
            Positioned(
              left: -_bleed,
              right: -_bleed,
              bottom: -_bleed,
              height: _chartHeight,
              child: SpeedChart(context, SpeedDirection.upload, history),
            ),
            Positioned(
              left: -_bleed,
              right: -_bleed,
              bottom: -_bleed,
              height: _chartHeight,
              child: SpeedChart(context, SpeedDirection.download, history),
            ),
            Padding(
              padding: dashboardCardPadding(
                density,
              ).copyWith(bottom: _chartHeight * 0.6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 6,
                children: [
                  DashboardCardHeader(
                    glyph: AppGlyphs.speed,
                    title: l10n.dashCardSpeed,
                  ),
                  line(SpeedDirection.upload),
                  line(SpeedDirection.download),
                ],
              ),
            ),
          ],
        ),
      );
    }
    final state = ref.watch(nodesProvider);
    final large = size == DashboardCardSize.large;
    return OverviewCard(
      glyph: AppGlyphs.speed,
      title: l10n.dashCardSpeed,
      child: Row(
        spacing: 10,
        children: [
          for (final direction in SpeedDirection.values)
            Expanded(
              child: SpeedTile(
                direction: direction,
                history: history,
                compact: !large && DashboardDensityScope.of(context).isDesktop,
                total: large
                    ? (direction == SpeedDirection.upload
                          ? state.totalTrafficUp
                          : state.totalTrafficDown)
                    : null,
              ),
            ),
        ],
      ),
    );
  }
}

class ResourcesCard extends ConsumerWidget {
  const ResourcesCard({super.key, required this.size});

  final DashboardCardSize size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final state = ref.watch(nodesProvider);
    final online = [
      for (final node in state.nodes)
        if (state.statusOf(node.uuid) case final status? when status.online)
          status,
    ];
    double average(double Function(NodeStatus status) of) => online.isEmpty
        ? 0
        : online.fold<double>(0, (sum, status) => sum + of(status)) /
              online.length;
    final items = [
      (l10n.dashCpu, average((status) => status.cpuFraction)),
      (l10n.dashMemory, average((status) => status.ramFraction)),
      (l10n.dashDisk, average((status) => status.diskFraction)),
    ];
    final Widget body;
    if (online.isEmpty) {
      body = _AllClear(l10n.dashNoOnline, ok: false);
    } else if (size == DashboardCardSize.small) {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          for (final (label, value) in items)
            UsageRow(label: label, value: value, stacked: true),
        ],
      );
    } else {
      final ring = size == DashboardCardSize.large ? 92.0 : 72.0;
      body = Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          for (final (label, value) in items)
            Flexible(
              child: UsageRing(value: value, label: label, size: ring),
            ),
        ],
      );
    }
    return OverviewCard(
      glyph: AppGlyphs.cpu,
      title: l10n.dashCardResources,
      trailing: [
        if (size != DashboardCardSize.small && online.isNotEmpty)
          Text(
            [online.length, l10n.online].join(' '),
            style: DashboardText.label(context),
          ),
      ],
      child: body,
    );
  }
}

int _limitOf(DashboardCardSize size) =>
    size == DashboardCardSize.large ? 10 : 5;

class OfflineCard extends ConsumerWidget {
  const OfflineCard({super.key, required this.size});

  final DashboardCardSize size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final state = ref.watch(nodesProvider);
    final offline = [
      for (final node in state.nodes)
        if (!state.isOnline(node.uuid)) node,
    ];
    return OverviewCard(
      glyph: AppGlyphs.wifiOff,
      glyphColor: offline.isEmpty ? null : DashboardColors.of(context).error,
      title: l10n.dashCardOffline,
      trailing: [
        if (offline.isNotEmpty)
          DashboardChip(
            label: offline.length.toString(),
            tone: DashboardChipTone.error,
          ),
      ],
      onTap: offline.isEmpty
          ? null
          : () => _openNodes(context, status: NodeStatusFilter.offline),
      child: offline.isEmpty
          ? _AllClear(l10n.dashAllOnline)
          : _RowList(
              limit: _limitOf(size),
              rows: [
                for (final node in offline)
                  NodeListRow(
                    node: node,
                    trailing: Text(
                      shortTime(
                        state.statusOf(node.uuid)?.time ?? node.lastSeenAt,
                      ),
                      style: DashboardText.label(context),
                    ),
                    onTap: () => _openNode(context, node),
                  ),
              ],
            ),
    );
  }
}

class ExpiringCard extends ConsumerWidget {
  const ExpiringCard({super.key, required this.size});

  final DashboardCardSize size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final nodes = ref.watch(nodesProvider.select((state) => state.nodes));
    final expiring = [
      for (final node in nodes)
        if (node.daysLeft case final days? when days <= 30) (node, days),
    ]..sort((a, b) => a.$2.compareTo(b.$2));
    return OverviewCard(
      glyph: AppGlyphs.clock,
      glyphColor: expiring.isEmpty ? null : DashboardColors.of(context).warn,
      title: l10n.dashCardExpiring,
      trailing: [
        if (expiring.isNotEmpty)
          DashboardChip(
            label: expiring.length.toString(),
            tone: DashboardChipTone.warn,
          ),
      ],
      onTap: expiring.isEmpty
          ? null
          : () => _openNodes(context, status: NodeStatusFilter.expiring),
      child: expiring.isEmpty
          ? _AllClear(l10n.dashNoExpiring)
          : _RowList(
              limit: _limitOf(size),
              rows: [
                for (final (node, days) in expiring)
                  NodeListRow(
                    node: node,
                    trailing: ExpiryChip(daysLeft: days, short: true),
                    onTap: () => _openNode(context, node),
                  ),
              ],
            ),
    );
  }
}

class TrafficAlertCard extends ConsumerWidget {
  const TrafficAlertCard({super.key, required this.size});

  final DashboardCardSize size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final state = ref.watch(nodesProvider);
    final colors = DashboardColors.of(context);
    final alerts = [
      for (final node in state.nodes)
        if (trafficFractionOf(node, state.statusOf(node.uuid))
            case final fraction? when fraction >= 0.8)
          (node, fraction),
    ]..sort((a, b) => b.$2.compareTo(a.$2));
    return OverviewCard(
      glyph: AppGlyphs.warning,
      glyphColor: alerts.isEmpty ? null : colors.warn,
      title: l10n.dashCardTrafficAlert,
      trailing: [
        if (alerts.isNotEmpty)
          DashboardChip(
            label: alerts.length.toString(),
            tone: DashboardChipTone.warn,
          ),
      ],
      onTap: alerts.isEmpty
          ? null
          : () => _openNodes(context, status: NodeStatusFilter.trafficAlert),
      child: alerts.isEmpty
          ? _AllClear(l10n.dashNoTrafficAlert)
          : _RowList(
              limit: _limitOf(size),
              rows: [
                for (final (node, fraction) in alerts)
                  NodeListRow(
                    node: node,
                    subtitle: Row(
                      spacing: 8,
                      children: [
                        Expanded(
                          child: DashboardUsageBar(value: fraction, height: 5),
                        ),
                        Text(
                          quotaText(node, state.statusOf(node.uuid)),
                          style: DashboardText.label(context),
                        ),
                      ],
                    ),
                    trailing: SizedBox(
                      width: 44,
                      child: Text(
                        Format.ratio(fraction),
                        textAlign: TextAlign.end,
                        style: DashboardText.label(
                          context,
                          color: colors.usage(context, fraction),
                        ),
                      ),
                    ),
                    onTap: () => _openNode(context, node),
                  ),
              ],
            ),
    );
  }
}

class RegionsCard extends ConsumerWidget {
  const RegionsCard({super.key, required this.size});

  final DashboardCardSize size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final state = ref.watch(nodesProvider);
    final counts = <String, (int, int)>{};
    for (final node in state.nodes) {
      final region = regionFlag(node.region);
      final (total, online) = counts[region] ?? (0, 0);
      counts[region] = (
        total + 1,
        online + (state.isOnline(node.uuid) ? 1 : 0),
      );
    }
    final regions = counts.entries.toList()
      ..sort((a, b) => b.value.$1.compareTo(a.value.$1));
    final large = size == DashboardCardSize.large;
    final shown = large ? regions : regions.take(12).toList();
    final colors = DashboardColors.of(context);
    return OverviewCard(
      glyph: AppGlyphs.language,
      title: l10n.dashCardRegions,
      trailing: [
        Text(regions.length.toString(), style: DashboardText.label(context)),
      ],
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final MapEntry(key: region, value: (total, online)) in shown)
            DashboardBlock(
              radius: DashboardCorner.badge,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              onTap: () => _openNodes(context, region: region),
              semanticLabel: region.isEmpty ? l10n.dashUnknownRegion : region,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  if (region.isEmpty)
                    Text(
                      l10n.dashUnknownRegion,
                      style: DashboardText.rowTitle(context),
                    )
                  else
                    RegionFlag(region, size: 18),
                  Text(
                    large ? '$online/$total' : '$total',
                    style: DashboardText.figure(
                      context,
                      AppTextStyle.subheadline,
                      color: online == total ? null : colors.warn,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class GroupsCard extends ConsumerWidget {
  const GroupsCard({super.key, required this.size});

  final DashboardCardSize size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final state = ref.watch(nodesProvider);
    final counts = <String, (int, int)>{};
    for (final node in state.nodes) {
      final (total, online) = counts[node.group] ?? (0, 0);
      counts[node.group] = (
        total + 1,
        online + (state.isOnline(node.uuid) ? 1 : 0),
      );
    }
    final groups = counts.entries.toList()
      ..sort((a, b) {
        if (a.key.isEmpty != b.key.isEmpty) return a.key.isEmpty ? 1 : -1;
        return a.key.compareTo(b.key);
      });
    final colors = DashboardColors.of(context);
    final limit = size == DashboardCardSize.large ? 12 : 6;
    final rest = groups.length - limit;
    return OverviewCard(
      glyph: AppGlyphs.layers,
      title: l10n.dashCardGroups,
      trailing: [
        Text(groups.length.toString(), style: DashboardText.label(context)),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final MapEntry(key: group, value: (total, online))
              in groups.take(limit))
            PressSurface(
              fill: Colors.transparent,
              shape: AppShape.all(DashboardCorner.tableHeader),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              onPressed: () => _openNodes(
                context,
                group: group.isEmpty ? NodeFilters.ungrouped : group,
              ),
              child: Row(
                spacing: 10,
                children: [
                  Expanded(
                    flex: 3,
                    child: Text(
                      group.isEmpty ? l10n.dashUngrouped : group,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DashboardText.rowTitle(context),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: DashboardUsageBar(
                      value: total == 0 ? 0 : online / total,
                      color: online == total ? colors.ok : colors.warn,
                      height: 5,
                    ),
                  ),
                  SizedBox(
                    width: 48,
                    child: Text(
                      '$online/$total',
                      textAlign: TextAlign.end,
                      style: DashboardText.label(context),
                    ),
                  ),
                ],
              ),
            ),
          if (rest > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 6, 6, 0),
              child: Text(
                l10n.dashMore(rest),
                style: DashboardText.label(context),
              ),
            ),
        ],
      ),
    );
  }
}

class TopCpuCard extends ConsumerWidget {
  const TopCpuCard({super.key, required this.size});

  final DashboardCardSize size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final state = ref.watch(nodesProvider);
    final busy = [
      for (final node in state.nodes)
        if (state.statusOf(node.uuid) case final status? when status.online)
          (node, status),
    ]..sort((a, b) => (b.$2.cpu ?? 0).compareTo(a.$2.cpu ?? 0));
    final limit = size == DashboardCardSize.large ? 10 : 5;
    return OverviewCard(
      glyph: AppGlyphs.bolt,
      title: l10n.dashCardTopCpu,
      child: busy.isEmpty
          ? _AllClear(l10n.dashNoOnline, ok: false)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (node, status) in busy.take(math.max(1, limit)))
                  NodeListRow(
                    node: node,
                    subtitle: DashboardUsageBar(
                      value: status.cpuFraction,
                      height: 5,
                    ),
                    trailing: SizedBox(
                      width: 48,
                      child: Text(
                        Format.percent(status.cpu),
                        textAlign: TextAlign.end,
                        style: DashboardText.label(context),
                      ),
                    ),
                    onTap: () => _openNode(context, node),
                  ),
              ],
            ),
    );
  }
}
