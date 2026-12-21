import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../../flclash/dashboard/dashboard.dart';
import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../models/node.dart';
import '../../util/format.dart';

/// A region as its flag: Komari keeps a flag emoji, older panels a two-letter
/// country code.
String regionFlag(String region) {
  final text = region.trim();
  if (RegExp(r'^[A-Za-z]{2}$').hasMatch(text)) {
    final upper = text.toUpperCase();
    return String.fromCharCodes([
      for (final unit in upper.codeUnits) 0x1F1E6 + unit - 0x41,
    ]);
  }
  return text;
}

class RegionFlag extends StatelessWidget {
  const RegionFlag(this.region, {super.key, this.size = 18});

  final String region;
  final double size;

  @override
  Widget build(BuildContext context) {
    final flag = regionFlag(region);
    if (flag.isEmpty) {
      return GlyphIcon(
        AppGlyphs.language,
        size: size,
        color: context.colorScheme.onSurfaceVariant,
      );
    }
    return Text(
      flag,
      maxLines: 1,
      textScaler: TextScaler.noScaling,
      style: TextStyle(fontSize: size * 0.92, height: 1.1),
    );
  }
}

class OnlineDot extends StatelessWidget {
  const OnlineDot({super.key, required this.online, this.size = 8});

  final bool online;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = DashboardColors.of(context);
    return Semantics(
      label: online ? context.l10n.online : context.l10n.offline,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: online ? colors.ok : colors.error,
          shape: AppShape.circle,
        ),
        child: SizedBox.square(dimension: size),
      ),
    );
  }
}

/// Expired in error, a week or less in warning, the rest idle.
class ExpiryChip extends StatelessWidget {
  const ExpiryChip({super.key, required this.daysLeft, this.short = false});

  final int daysLeft;

  /// Only the days, for a narrow card.
  final bool short;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tone = daysLeft < 0
        ? DashboardChipTone.error
        : daysLeft <= 7
        ? DashboardChipTone.warn
        : DashboardChipTone.idle;
    return DashboardChip(
      tone: tone,
      label: daysLeft < 0
          ? l10n.expired
          : short
          ? l10n.dashDays(daysLeft)
          : l10n.daysLeft(daysLeft),
    );
  }
}

/// A tag of the panel's: `1Gbps<green>` reads as "1Gbps" in green.
class NodeTag {
  const NodeTag(this.label, this.color);

  final String label;
  final String? color;

  static final _colored = RegExp(r'^(.*)<([A-Za-z]+)>$');

  static List<NodeTag> of(Node node) => [
    for (final tag in node.tagList)
      if (_colored.firstMatch(tag) case final match?)
        NodeTag(match.group(1)!.trim(), match.group(2)!.toLowerCase())
      else
        NodeTag(tag, null),
  ];

  Color? tint() => switch (color) {
    'red' => const Color(0xFFE5484D),
    'orange' => const Color(0xFFF76B15),
    'amber' || 'yellow' => const Color(0xFFD9A400),
    'green' || 'grass' => const Color(0xFF30A46C),
    'teal' || 'cyan' || 'mint' => const Color(0xFF12A594),
    'blue' || 'sky' || 'indigo' => const Color(0xFF3E63DD),
    'purple' || 'violet' || 'plum' => const Color(0xFF8E4EC6),
    'pink' || 'crimson' || 'ruby' => const Color(0xFFD6409F),
    'brown' || 'bronze' || 'gold' => const Color(0xFFA18072),
    'gray' || 'grey' || 'slate' => const Color(0xFF8B8D98),
    _ => null,
  };
}

class NodeTagChip extends StatelessWidget {
  const NodeTagChip(this.tag, {super.key});

  final NodeTag tag;

  @override
  Widget build(BuildContext context) {
    final colors = DashboardColors.of(context);
    final tint = tag.tint();
    final foreground = tint ?? context.colorScheme.onSurfaceVariant;
    return Container(
      height: 20,
      padding: const EdgeInsets.symmetric(horizontal: 7),
      decoration: ShapeDecoration(
        color: tint == null ? colors.tone : tint.withValues(alpha: 0.14),
        shape: AppShape.full,
      ),
      child: Center(
        widthFactor: 1,
        child: Text(
          tag.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyle.caption2
              .of(context, emphasized: true)
              .copyWith(color: foreground),
        ),
      ),
    );
  }
}

/// The share of its traffic limit a node has used, or null without a limit.
double? trafficFractionOf(Node node, NodeStatus? status) {
  final limit = node.trafficLimit;
  if (limit == null || limit <= 0 || status == null) return null;
  return status.trafficUsed(node.trafficLimitType) / limit;
}

/// The traffic a node has used of its limit, as "12 GB / 1 TB".
String quotaText(Node node, NodeStatus? status, {int digits = 0}) => [
  Format.bytes(status?.trafficUsed(node.trafficLimitType), digits: digits),
  Format.bytes(node.trafficLimit, digits: 0),
].join(' / ');

/// A byte count split into its figure and its unit, for a figure set large.
(String, String) splitBytes(num? bytes) {
  final text = Format.bytes(bytes);
  final space = text.lastIndexOf(' ');
  if (space < 0) return (text, '');
  return (text.substring(0, space), text.substring(space + 1));
}

/// A time as short as it can be told: the clock today, the day this year.
String shortTime(DateTime? time) {
  if (time == null) return '–';
  final now = DateTime.now();
  if (time.year == now.year && time.month == now.month && time.day == now.day) {
    return DateFormat('HH:mm').format(time);
  }
  if (time.year == now.year) return DateFormat('MM-dd HH:mm').format(time);
  return DateFormat('yyyy-MM-dd').format(time);
}

/// A large figure followed by its unit in the secondary color, as FlClash's
/// dashboard sets them.
class DashboardFigure extends StatelessWidget {
  const DashboardFigure({
    super.key,
    required this.value,
    this.unit = '',
    this.style = AppTextStyle.title2,
    this.unitStyle = AppTextStyle.footnote,
    this.color,
  });

  final String value;
  final String unit;
  final AppTextStyle style;
  final AppTextStyle unitStyle;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: value,
            style: DashboardText.figure(context, style, color: color),
          ),
          if (unit.isNotEmpty)
            TextSpan(
              text: ' $unit',
              style: DashboardText.unit(context, unitStyle),
            ),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}

/// A ring of ticks lit up to [value], with the share and a label inside.
class UsageRing extends StatelessWidget {
  const UsageRing({
    super.key,
    required this.value,
    required this.label,
    this.caption,
    this.size = 72,
    this.color,
  });

  final double value;
  final String label;
  final String? caption;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = DashboardColors.of(context);
    final value = this.value.isFinite ? this.value.clamp(0.0, 1.0) : 0.0;
    final on = color ?? colors.usage(context, value);
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        SizedBox.square(
          dimension: size,
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: value),
            duration: context.motionDuration(commonDuration),
            curve: Easing.standard,
            builder: (context, shown, child) => CustomPaint(
              painter: PercentRingPainter(
                value: shown,
                on: on,
                off: colors.track,
                strokeScale: 1.12,
              ),
              child: child,
            ),
            child: Padding(
              padding: EdgeInsets.all(size * 0.24),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  Format.ratio(value),
                  maxLines: 1,
                  style: AppTextStyle.headline
                      .of(context, emphasized: true)
                      .toTabular,
                ),
              ),
            ),
          ),
        ),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyle.caption1
              .of(context, emphasized: true)
              .copyWith(color: context.colorScheme.onSurfaceVariant),
        ),
        if (caption case final caption?)
          Text(
            caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: DashboardText.label(context),
          ),
      ],
    );
  }
}

/// A label, a usage bar and the share, in one line or as a stack.
class UsageRow extends StatelessWidget {
  const UsageRow({
    super.key,
    required this.label,
    required this.value,
    this.detail,
    this.stacked = false,
  });

  final String label;
  final double value;
  final String? detail;
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    final style = DashboardText.label(context);
    final text = detail ?? Format.ratio(value);
    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: style,
                ),
              ),
              Text(text, maxLines: 1, style: style),
            ],
          ),
          DashboardUsageBar(value: value, height: 5),
        ],
      );
    }
    return Row(
      spacing: 8,
      children: [
        SizedBox(
          width: 40,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        ),
        Expanded(child: DashboardUsageBar(value: value, height: 5)),
        SizedBox(
          width: 44,
          child: Text(
            text,
            maxLines: 1,
            textAlign: TextAlign.end,
            style: style,
          ),
        ),
      ],
    );
  }
}

/// 尺寸: how much each card shows, as FlClash's ProxyCardType.
enum NodeCardSize { loose, standard, compact }

/// 图标样式: a node's region as its flag, as its code, or not at all.
enum NodeIconStyle { flag, code, hidden }

/// What the node list's cards show, as its menu sets.
class NodeCardStyle extends InheritedWidget {
  const NodeCardStyle({
    super.key,
    this.size = NodeCardSize.standard,
    this.icon = NodeIconStyle.flag,
    required super.child,
  });

  final NodeCardSize size;
  final NodeIconStyle icon;

  static NodeCardStyle? _of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<NodeCardStyle>();

  static NodeCardSize sizeOf(BuildContext context) =>
      _of(context)?.size ?? NodeCardSize.standard;

  static NodeIconStyle iconOf(BuildContext context) =>
      _of(context)?.icon ?? NodeIconStyle.flag;

  @override
  bool updateShouldNotify(NodeCardStyle oldWidget) =>
      size != oldWidget.size || icon != oldWidget.icon;
}

/// The letters of a region, from its code or its flag: "JP" for 🇯🇵.
String regionCode(String region) {
  final runes = region.runes.toList();
  if (runes.isNotEmpty && runes.every((r) => r >= 0x1F1E6 && r <= 0x1F1FF)) {
    return String.fromCharCodes(runes.map((r) => r - 0x1F1E6 + 0x41));
  }
  final letters = region.replaceAll(RegExp('[^A-Za-z]'), '');
  return letters.length <= 3
      ? letters.toUpperCase()
      : letters.substring(0, 3).toUpperCase();
}

/// The region icon of a card, as the list's icon style asks; none when it
/// is hidden, so that a row keeps no gap for it.
List<Widget> regionIcons(
  BuildContext context,
  String region, {
  double size = 18,
}) {
  switch (NodeCardStyle.iconOf(context)) {
    case NodeIconStyle.hidden:
      return const [];
    case NodeIconStyle.flag:
      return [RegionFlag(region, size: size)];
    case NodeIconStyle.code:
      final code = regionCode(region);
      final scheme = context.colorScheme;
      return [
        Container(
          height: size,
          constraints: BoxConstraints(minWidth: size * 1.3),
          padding: const EdgeInsets.symmetric(horizontal: 4),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(size * 0.22),
          ),
          child: Text(
            code.isEmpty ? '–' : code,
            maxLines: 1,
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              fontSize: size * 0.5,
              height: 1,
              fontWeight: FontWeight.w700,
              color: scheme.onSurfaceVariant,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ];
  }
}

/// The tags of a node on one line, clipped where they run out of room.
class NodeTagLine extends StatelessWidget {
  const NodeTagLine({super.key, required this.tags});

  final List<NodeTag> tags;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 20,
      child: ClipRect(
        child: OverflowBox(
          alignment: AlignmentDirectional.centerStart,
          maxWidth: double.infinity,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [for (final tag in tags) NodeTagChip(tag)],
          ),
        ),
      ),
    );
  }
}

/// Speed both ways, the traffic and the uptime, as small figures.
class NodeFooter extends StatelessWidget {
  const NodeFooter({
    super.key,
    required this.node,
    required this.status,
    this.speeds = true,
  });

  final Node node;
  final NodeStatus? status;

  /// Without the speeds where the card shows them already.
  final bool speeds;

  @override
  Widget build(BuildContext context) {
    final status = this.status;
    final style = DashboardText.label(context);
    Widget item(Glyph glyph, String text, {Color? color}) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 3,
      children: [
        GlyphIcon(glyph, size: 13, color: color ?? style.color),
        Text(text, maxLines: 1, style: style),
      ],
    );
    final days = node.daysLeft;
    return Wrap(
      spacing: 12,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (speeds) ...[
          item(
            AppGlyphs.arrowUp,
            Format.speed(status?.netOut),
            color: DashboardColors.of(context).series2,
          ),
          item(
            AppGlyphs.arrowDown,
            Format.speed(status?.netIn),
            color: context.colorScheme.primary,
          ),
        ],
        if (status != null)
          item(
            AppGlyphs.dataUsage,
            Format.bytes((status.netTotalUp ?? 0) + (status.netTotalDown ?? 0)),
          ),
        if (status?.uptime case final uptime? when status!.online)
          item(AppGlyphs.clock, Format.uptime(uptime)),
        if (days != null) ExpiryChip(daysLeft: days, short: true),
      ],
    );
  }
}

/// Load, processes and connections, for the loose cards.
class NodeDetailsLine extends StatelessWidget {
  const NodeDetailsLine({super.key, required this.status});

  final NodeStatus? status;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final status = this.status;
    final online = status?.online ?? false;
    String count(double? value) =>
        value == null ? '–' : value.round().toString();
    final parts = online
        ? [
            '${l10n.detailLoad} ${status!.load?.toStringAsFixed(2) ?? '–'}',
            '${l10n.detailProcesses} ${count(status.process)}',
            '${l10n.detailConnections} ${count(status.connections)} / ${count(status.connectionsUdp)}',
            if (status.temp case final temp? when temp > 0) '${temp.round()}°C',
          ]
        : const ['–'];
    return Text(
      parts.join(' · '),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: DashboardText.label(
        context,
      ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
    );
  }
}

/// One node as a row of the list style. Standard: its name and uptime over
/// CPU, memory and disk with the speeds, about nine to a phone screen;
/// compact: one line; loose: a third line of load, traffic and expiry.
class NodeCompactRow extends StatelessWidget {
  const NodeCompactRow({
    super.key,
    required this.node,
    required this.status,
    this.onTap,
  });

  final Node node;
  final NodeStatus? status;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final size = NodeCardStyle.sizeOf(context);
    final status = this.status;
    final online = status?.online ?? false;
    final label = DashboardText.label(context);
    final figures = label.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final uptime = online ? status!.uptime : null;
    Widget meter(String name, double? value, String text) => UsageRow(
      label: name,
      value: online ? value ?? 0 : 0,
      detail: online ? text : '–',
      stacked: true,
    );
    Widget speed(String arrow, double? value) => Text(
      '$arrow ${Format.speed(online ? value : null)}',
      maxLines: 1,
      overflow: TextOverflow.fade,
      softWrap: false,
      style: figures,
    );
    final speeds = SizedBox(
      width: 80,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [speed('↑', status?.netOut), speed('↓', status?.netIn)],
      ),
    );
    final name = Text(
      node.displayName,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppTextStyle.subheadline.of(context, emphasized: true),
    );
    final cpu = meter(
      l10n.nodesCpu,
      status?.cpuFraction,
      Format.percent(status?.cpu),
    );
    final ram = meter(
      l10n.nodesMemory,
      status?.ramFraction,
      Format.ratio(status?.ramFraction),
    );
    final Widget body;
    if (size == NodeCardSize.compact) {
      body = Row(
        spacing: 10,
        children: [
          ...regionIcons(context, node.region, size: 18),
          OnlineDot(online: online),
          Expanded(child: name),
          SizedBox(width: 60, child: cpu),
          SizedBox(width: 60, child: ram),
          speeds,
        ],
      );
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          Row(
            spacing: 8,
            children: [
              ...regionIcons(context, node.region, size: 18),
              OnlineDot(online: online),
              Expanded(child: name),
              if (uptime != null)
                Text(Format.uptime(uptime), style: figures)
              else if (status != null)
                Text(l10n.offline, style: label),
            ],
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: 12,
            children: [
              Expanded(child: cpu),
              Expanded(child: ram),
              Expanded(
                child: meter(
                  l10n.nodesDisk,
                  status?.diskFraction,
                  Format.ratio(status?.diskFraction),
                ),
              ),
              speeds,
            ],
          ),
          if (size == NodeCardSize.loose)
            Row(
              spacing: 10,
              children: [
                Expanded(child: NodeDetailsLine(status: status)),
                Flexible(
                  child: NodeFooter(node: node, status: status, speeds: false),
                ),
              ],
            ),
        ],
      );
    }
    return DashboardCard(
      onTap: onTap,
      semanticLabel: node.displayName,
      padding: switch (size) {
        NodeCardSize.compact => const EdgeInsets.fromLTRB(12, 8, 12, 8),
        NodeCardSize.standard => const EdgeInsets.fromLTRB(14, 10, 14, 12),
        NodeCardSize.loose => const EdgeInsets.fromLTRB(16, 14, 16, 14),
      },
      child: Opacity(opacity: online || status == null ? 1 : 0.72, child: body),
    );
  }
}
