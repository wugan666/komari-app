// The speed tiles are adapted from FlClash
// lib/views/dashboard/widgets/traffic.dart (GPL-3.0).
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../flclash/dashboard/dashboard.dart';
import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../state/instances.dart';
import '../../state/nodes.dart';
import '../../util/format.dart';
import '../nodes/node_widgets.dart';

const _minSpeedScale = 8 * 1024.0;

/// The last [capacity] speed samples, the front end's own: the panel reports
/// only the speed of the moment.
@immutable
class SpeedHistory {
  const SpeedHistory({
    this.up = const [],
    this.down = const [],
    this.revision = 0,
  });

  static const capacity = 60;

  final List<double> up;
  final List<double> down;

  /// Advances by one with each sample.
  final int revision;

  double get latestUp => up.isEmpty ? 0 : up.last;
  double get latestDown => down.isEmpty ? 0 : down.last;

  List<double> of(SpeedDirection direction) =>
      direction == SpeedDirection.upload ? up : down;

  SpeedHistory add(double upload, double download) {
    List<double> push(List<double> list, double value) {
      final next = [...list, value];
      return next.length > capacity
          ? next.sublist(next.length - capacity)
          : next;
    }

    return SpeedHistory(
      up: push(up, upload),
      down: push(down, download),
      revision: revision + 1,
    );
  }
}

/// The summed speed of every node of the panel, sampled at each poll.
final speedHistoryProvider =
    NotifierProvider<SpeedHistoryNotifier, SpeedHistory>(
      SpeedHistoryNotifier.new,
    );

class SpeedHistoryNotifier extends Notifier<SpeedHistory> {
  @override
  SpeedHistory build() {
    ref.watch(clientProvider);
    ref.listen(nodesProvider, (previous, next) {
      final at = next.updatedAt;
      if (at == null || at == previous?.updatedAt) return;
      state = state.add(next.totalUpload, next.totalDownload);
    });
    final now = ref.read(nodesProvider);
    return now.updatedAt == null
        ? const SpeedHistory()
        : const SpeedHistory().add(now.totalUpload, now.totalDownload);
  }
}

enum SpeedDirection {
  upload,
  download;

  Glyph get glyph => this == upload ? AppGlyphs.arrowUp : AppGlyphs.arrowDown;

  Color colorOf(BuildContext context) => this == upload
      ? DashboardColors.of(context).series2
      : context.colorScheme.primary;

  Color glyphColorOf(BuildContext context) => this == upload
      ? context.colorScheme.onSurfaceVariant
      : context.colorScheme.primary;

  String labelOf(BuildContext context) =>
      this == upload ? context.l10n.upload : context.l10n.download;
}

/// The window of one direction, scrolling a sample at a time.
class SpeedChart extends LineChart {
  SpeedChart(BuildContext context, SpeedDirection direction, this.history)
    : super.monotone(
        key: ValueKey(direction),
        values: history.of(direction),
        revision: history.revision,
        capacity: SpeedHistory.capacity,
        minScale: _minSpeedScale,
        color: direction.colorOf(context),
      );

  final SpeedHistory history;

  @override
  int? appendedSince(SpeedChart previous) {
    if (revision == previous.revision && history != previous.history) {
      return null;
    }
    return super.appendedSince(previous);
  }
}

/// One direction on a block of its own, the chart filling it under the
/// title row, behind the figure and the total.
class SpeedTile extends StatelessWidget {
  const SpeedTile({
    super.key,
    required this.direction,
    required this.history,
    this.total,
    this.compact = false,
  });

  final SpeedDirection direction;
  final SpeedHistory history;
  final num? total;
  final bool compact;

  static const _aspectRatio = 1.45;
  static const _padding = EdgeInsets.fromLTRB(14, 12, 14, 10);
  static const _titleGap = 4.0;
  static const _bleed = 2.0;

  @override
  Widget build(BuildContext context) {
    final color = direction.glyphColorOf(context);
    final (value, unit) = splitBytes(history.of(direction).lastOrNull ?? 0);
    final scale = DashboardDensityScope.scaleOf(context);
    final chartTop =
        _padding.top + _titleGap + AppTextStyle.footnote.leading * scale;
    final values = history.of(direction);
    final peak = values.fold<double>(0, (peak, v) => v > peak ? v : peak);
    final total = this.total;
    return LayoutBuilder(
      builder: (context, constraints) {
        return Container(
          constraints: BoxConstraints(
            minHeight: compact ? 0 : constraints.maxWidth / _aspectRatio,
          ),
          clipBehavior: Clip.antiAlias,
          decoration: ShapeDecoration(
            color: DashboardColors.of(context).tone,
            shape: AppShape.all(DashboardCorner.mobileBlock),
          ),
          child: Stack(
            children: [
              Positioned(
                left: -_bleed,
                right: -_bleed,
                top: chartTop,
                bottom: -_bleed,
                child: SpeedChart(context, direction, history),
              ),
              Padding(
                padding: _padding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      spacing: 4,
                      children: [
                        GlyphIcon(direction.glyph, size: 16, color: color),
                        Flexible(
                          child: Text(
                            direction.labelOf(context),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyle.footnote
                                .of(context, emphasized: true)
                                .copyWith(
                                  color: context.colorScheme.onSurfaceVariant,
                                ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: _titleGap),
                    DashboardFigure(
                      value: value,
                      unit: '$unit/s',
                      style: compact
                          ? AppTextStyle.title3
                          : AppTextStyle.title1,
                    ),
                    Text(
                      total != null
                          ? Format.bytes(total)
                          : context.l10n.dashPeak(Format.speed(peak)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DashboardText.label(context),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
