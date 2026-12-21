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

/// One node in two lines: its flag, name and uptime, then CPU, memory and
/// disk with the current speeds, so a phone shows about nine at once.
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
    final status = this.status;
    final online = status?.online ?? false;
    final label = DashboardText.label(context);
    final figures = label.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final uptime = online ? status!.uptime : null;
    Widget meter(String name, double? value, String text) => Expanded(
      child: UsageRow(
        label: name,
        value: online ? value ?? 0 : 0,
        detail: online ? text : '–',
        stacked: true,
      ),
    );
    Widget speed(String arrow, double? value) => Text(
      '$arrow ${Format.speed(online ? value : null)}',
      maxLines: 1,
      overflow: TextOverflow.fade,
      softWrap: false,
      style: figures,
    );
    return DashboardCard(
      onTap: onTap,
      semanticLabel: node.displayName,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      child: Opacity(
        opacity: online || status == null ? 1 : 0.72,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            Row(
              spacing: 8,
              children: [
                RegionFlag(node.region, size: 18),
                OnlineDot(online: online),
                Expanded(
                  child: Text(
                    node.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyle.subheadline.of(
                      context,
                      emphasized: true,
                    ),
                  ),
                ),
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
                meter(
                  l10n.nodesCpu,
                  status?.cpuFraction,
                  Format.percent(status?.cpu),
                ),
                meter(
                  l10n.nodesMemory,
                  status?.ramFraction,
                  Format.ratio(status?.ramFraction),
                ),
                meter(
                  l10n.nodesDisk,
                  status?.diskFraction,
                  Format.ratio(status?.diskFraction),
                ),
                SizedBox(
                  width: 80,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      speed('↑', status?.netOut),
                      speed('↓', status?.netIn),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
