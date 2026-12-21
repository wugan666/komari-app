import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../../flclash/dashboard/dashboard.dart';
import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../models/metrics.dart';

/// One line of a [HistoryChart].
class HistorySeries {
  const HistorySeries({required this.label, required this.color, required this.points, this.id});

  final String label;
  final Color color;
  final List<MetricPoint> points;

  /// Tells lines with the same [label] apart, such as two ping tasks.
  final String? id;

  String get key => id ?? label;
}

/// The least round number at or above [value]: 1, 2, 2.5 or 5 by a power of
/// ten, so the top line of a chart reads plainly.
double niceCeil(double value) {
  if (!value.isFinite || value <= 0) return 1;
  final magnitude = math.pow(10, (math.log(value) / math.ln10).floor()).toDouble();
  final fraction = value / magnitude;
  final nice = fraction <= 1
      ? 1.0
      : fraction <= 2
      ? 2.0
      : fraction <= 2.5
      ? 2.5
      : fraction <= 5
      ? 5.0
      : 10.0;
  return nice * magnitude;
}

/// Several series laid on one grid of [length] instants from [start] to
/// [end], so lines that report at their own pace still share the time axis.
class _Grid {
  const _Grid({required this.start, required this.end, required this.raw, required this.values, required this.top});

  final DateTime start;
  final DateTime end;

  /// The mean of each bucket, null where a series reported nothing.
  final List<List<double?>> raw;

  /// [raw] with its gaps bridged, for the line.
  final List<List<double>> values;
  final double top;

  int get length => values.first.length;

  static const _maxLength = 300;

  static _Grid? of(List<HistorySeries> series) {
    final lists = [
      for (final line in series)
        [
          for (final point in line.points)
            if (point.value case final value? when value.isFinite) (point.time.millisecondsSinceEpoch, value),
        ],
    ];
    if (lists.isEmpty || lists.every((list) => list.isEmpty)) return null;
    var start = 0;
    var end = 0;
    var most = 0;
    var first = true;
    for (final list in lists) {
      most = math.max(most, list.length);
      for (final (time, _) in list) {
        if (first || time < start) start = time;
        if (first || time > end) end = time;
        first = false;
      }
    }
    final length = most.clamp(2, _maxLength);
    final span = math.max(1, end - start);
    final raw = <List<double?>>[];
    final values = <List<double>>[];
    var top = 0.0;
    for (final list in lists) {
      final sums = List<double>.filled(length, 0);
      final counts = List<int>.filled(length, 0);
      for (final (time, value) in list) {
        final index = ((time - start) / span * (length - 1)).round();
        sums[index] += value;
        counts[index]++;
      }
      final bins = [for (var i = 0; i < length; i++) counts[i] == 0 ? null : sums[i] / counts[i]];
      final line = _bridged(bins);
      for (final value in line) {
        top = math.max(top, value);
      }
      raw.add(bins);
      values.add(line);
    }
    return _Grid(
      start: DateTime.fromMillisecondsSinceEpoch(start),
      end: DateTime.fromMillisecondsSinceEpoch(end),
      raw: raw,
      values: values,
      top: top,
    );
  }

  /// Gaps drawn straight across between the values either side, the ends
  /// held at the nearest value.
  static List<double> _bridged(List<double?> bins) {
    final line = List<double>.filled(bins.length, 0);
    int? previous;
    for (var i = 0; i < bins.length; i++) {
      final value = bins[i];
      if (value == null) continue;
      if (previous == null) {
        for (var j = 0; j < i; j++) {
          line[j] = value;
        }
      } else {
        final from = bins[previous]!;
        for (var j = previous + 1; j < i; j++) {
          line[j] = from + (value - from) * (j - previous) / (i - previous);
        }
      }
      line[i] = value;
      previous = i;
    }
    if (previous != null) {
      for (var j = previous + 1; j < bins.length; j++) {
        line[j] = bins[previous]!;
      }
    }
    return line;
  }
}

/// A line of prism's chart that redraws its whole window with each set of
/// data, scaled to [scale] so the lines laid over it share an axis.
class _HistoryLine extends LineChart {
  _HistoryLine({super.key, required super.values, required super.color, required double scale})
    : super.monotone(revision: 0, capacity: math.max(2, values.length), minScale: scale);

  @override
  int? appendedSince(_HistoryLine previous) => null;
}

/// History over time: prism line charts laid over one another on a shared
/// scale, with the scale's top and middle, the span's ends, a legend for
/// more than one line, and a readout where a finger or the pointer rests.
/// A tap on a legend entry hides or shows its line, a long press shows it
/// alone; one line always stays.
class HistoryChart extends StatefulWidget {
  const HistoryChart({super.key, required this.series, required this.format, this.yMax, this.height = 150});

  final List<HistorySeries> series;
  final String Function(double value) format;

  /// The top of the scale, such as 100 for a percentage; else a round
  /// number over the highest value.
  final double? yMax;
  final double height;

  @override
  State<HistoryChart> createState() => _HistoryChartState();
}

class _HistoryChartState extends State<HistoryChart> {
  int? _scrub;
  final _hidden = <String>{};

  // The grid of the lines shown, kept while neither they nor the data change,
  // so the readout following a finger doesn't regrid every frame.
  _Grid? _grid;
  List<HistorySeries>? _gridSeries;
  int _gridRevision = -1;
  int _revision = 0;

  void _scrubTo(int? index) {
    if (index != _scrub) setState(() => _scrub = index);
  }

  bool _isShown(HistorySeries line) => !_hidden.contains(line.key);

  void _toggle(HistorySeries line) {
    final key = line.key;
    if (!_hidden.contains(key) && widget.series.where(_isShown).length <= 1) return;
    setState(() {
      if (!_hidden.remove(key)) _hidden.add(key);
      _revision++;
    });
  }

  /// Shows [line] alone, or every line again when it already is.
  void _solo(HistorySeries line) {
    final others = [
      for (final other in widget.series)
        if (other.key != line.key) other.key,
    ];
    final alone = _isShown(line) && others.every(_hidden.contains);
    setState(() {
      _hidden.clear();
      if (!alone) _hidden.addAll(others);
      _revision++;
    });
  }

  _Grid? _gridOf(List<HistorySeries> shown) {
    if (!identical(_gridSeries, widget.series) || _gridRevision != _revision) {
      _grid = _Grid.of(shown);
      _gridSeries = widget.series;
      _gridRevision = _revision;
    }
    return _grid;
  }

  @override
  Widget build(BuildContext context) {
    final label = DashboardText.label(context);
    var lines = [
      for (final (index, line) in widget.series.indexed)
        if (_isShown(line)) (index, line),
    ];
    // Lines that went away can leave every one still here hidden.
    if (lines.isEmpty) lines = [...widget.series.indexed];
    final legend = widget.series.length > 1
        ? Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              for (final line in widget.series)
                _LegendEntry(
                  series: line,
                  hidden: !lines.any((shown) => shown.$2.key == line.key),
                  style: label,
                  onTap: () => _toggle(line),
                  onLongPress: () => _solo(line),
                ),
            ],
          )
        : null;
    final grid = _gridOf([for (final (_, line) in lines) line]);
    if (grid == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          ?legend,
          SizedBox(
            height: widget.height * 0.6,
            child: Center(child: Text(context.l10n.detailNoData, style: label)),
          ),
        ],
      );
    }
    final yMax = widget.yMax;
    final scale = yMax != null && yMax > 0 && yMax >= grid.top ? yMax : niceCeil(grid.top);
    final colors = DashboardColors.of(context);
    final span = grid.end.difference(grid.start);
    final axis = span.inDays > 300
        ? DateFormat('yyyy-MM-dd')
        : span.inHours > 36
        ? DateFormat('MM-dd')
        : DateFormat.Hm();
    final readout = span.inHours > 36
        ? DateFormat('MM-dd HH:mm')
        : span.inMinutes <= 60
        ? DateFormat.Hms()
        : DateFormat.Hm();
    final height = widget.height;
    // A reload can leave fewer points than the readout was resting on.
    final scrub = switch (_scrub) {
      final index? => math.min(index, grid.length - 1),
      null => null,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        ?legend,
        SizedBox(
          height: height,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              int indexAt(double dx) => (dx / math.max(1, width) * (grid.length - 1)).round().clamp(0, grid.length - 1);
              final x = scrub == null ? 0.0 : scrub / (grid.length - 1) * width;
              return MouseRegion(
                onHover: (event) => _scrubTo(indexAt(event.localPosition.dx)),
                onExit: (_) => _scrubTo(null),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragStart: (details) => _scrubTo(indexAt(details.localPosition.dx)),
                  onHorizontalDragUpdate: (details) => _scrubTo(indexAt(details.localPosition.dx)),
                  onHorizontalDragEnd: (_) => _scrubTo(null),
                  onHorizontalDragCancel: () => _scrubTo(null),
                  onTapUp: (details) {
                    final index = indexAt(details.localPosition.dx);
                    _scrubTo(index == _scrub ? null : index);
                  },
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned.fill(
                        child: CustomPaint(painter: _GridPainter(color: colors.track)),
                      ),
                      for (final (row, (index, line)) in lines.indexed)
                        Positioned.fill(
                          child: _HistoryLine(
                            key: ValueKey(index),
                            values: grid.values[row],
                            color: line.color,
                            scale: scale,
                          ),
                        ),
                      PositionedDirectional(start: 0, top: 4, child: Text(widget.format(scale), style: label)),
                      PositionedDirectional(
                        start: 0,
                        top: height / 2 + 3,
                        child: Text(widget.format(scale / 2), style: label),
                      ),
                      if (scrub != null) ...[
                        Positioned.fill(
                          child: IgnorePointer(
                            child: CustomPaint(
                              painter: _ScrubPainter(x: x, color: context.colorScheme.onSurfaceVariant),
                            ),
                          ),
                        ),
                        Positioned(
                          top: 2,
                          left: x <= width / 2 ? x + 8 : null,
                          right: x > width / 2 ? width - x + 8 : null,
                          child: IgnorePointer(
                            child: _Readout(
                              time: readout.format(grid.start.add(span * (scrub / (grid.length - 1)))),
                              rows: [
                                for (final (row, (_, line)) in lines.indexed)
                                  (
                                    line,
                                    switch (grid.raw[row][scrub]) {
                                      final value? => widget.format(value),
                                      null => '–',
                                    },
                                  ),
                              ],
                              legend: widget.series.length > 1,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        Row(
          children: [
            Text(axis.format(grid.start), style: label),
            const Spacer(),
            Text(axis.format(grid.end), style: label),
          ],
        ),
      ],
    );
  }
}

/// A legend entry that hides or shows its line, dimmed and struck through
/// while hidden.
class _LegendEntry extends StatelessWidget {
  const _LegendEntry({
    required this.series,
    required this.hidden,
    required this.style,
    required this.onTap,
    required this.onLongPress,
  });

  final HistorySeries series;
  final bool hidden;
  final TextStyle style;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      toggled: !hidden,
      label: series.label,
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          onLongPress: onLongPress,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Opacity(
              opacity: hidden ? 0.45 : 1,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 5,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: ShapeDecoration(
                      color: hidden ? null : series.color,
                      shape: AppShape.circle.copyWith(side: BorderSide(color: series.color, width: 1.5)),
                    ),
                  ),
                  Text(series.label, style: hidden ? style.copyWith(decoration: TextDecoration.lineThrough) : style),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Readout extends StatelessWidget {
  const _Readout({required this.time, required this.rows, required this.legend});

  final String time;
  final List<(HistorySeries, String)> rows;
  final bool legend;

  @override
  Widget build(BuildContext context) {
    final colors = DashboardColors.of(context);
    final label = DashboardText.label(context);
    final value = AppTextStyle.footnote.of(context, emphasized: true).toTabular;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: ShapeDecoration(
        color: colors.card,
        shape: AppShape.all(DashboardCorner.badge),
        shadows: DashboardShadows.e2(context),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 2,
        children: [
          Text(time, style: label),
          for (final (series, text) in rows)
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 5,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: ShapeDecoration(color: series.color, shape: AppShape.circle),
                ),
                if (legend) Text(series.label, style: label),
                Text(text, style: value),
              ],
            ),
        ],
      ),
    );
  }
}

/// The scale's top, middle and zero, where prism's chart puts them.
class _GridPainter extends CustomPainter {
  const _GridPainter({required this.color});

  final Color color;

  static const _stroke = 2.0;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (final share in const [0.0, 0.5, 1.0]) {
      final y = size.height - share * (size.height - _stroke);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_GridPainter oldDelegate) => oldDelegate.color != color;
}

class _ScrubPainter extends CustomPainter {
  const _ScrubPainter({required this.x, required this.color});

  final double x;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawLine(
      Offset(x, 0),
      Offset(x, size.height),
      Paint()
        ..color = color.withValues(alpha: 0.6)
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_ScrubPainter oldDelegate) => oldDelegate.x != x || oldDelegate.color != color;
}
