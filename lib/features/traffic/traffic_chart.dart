import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../util/format.dart';
import 'traffic_models.dart';

/// 近 30 天每日流量的堆叠柱状图：下载在下、上传在上，点按或拖动查看某一天的数值。
class TrafficDailyChart extends StatefulWidget {
  const TrafficDailyChart({super.key, required this.days});

  final List<TrafficDay> days;

  @override
  State<TrafficDailyChart> createState() => _TrafficDailyChartState();
}

/// 分类色（参考配色的第 1、2 槽：蓝、橙），浅色 / 深色各自取值
({Color down, Color up}) trafficSeriesColors(BuildContext context) {
  final dark = context.colorScheme.brightness == Brightness.dark;
  return dark
      ? (down: const Color(0xFF338CED), up: const Color(0xFFE76624))
      : (down: const Color(0xFF257DE0), up: const Color(0xFFF47230));
}

class _TrafficDailyChartState extends State<TrafficDailyChart> {
  int? _selected;

  static const _axisWidth = 56.0;

  void _select(Offset local, double width) {
    final plot = width - _axisWidth;
    if (plot <= 0 || widget.days.isEmpty) return;
    final slot = plot / widget.days.length;
    final index = ((local.dx - _axisWidth) / slot).floor().clamp(0, widget.days.length - 1);
    if (index != _selected) setState(() => _selected = index);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    final colors = trafficSeriesColors(context);
    final caption = AppTextStyle.caption1.of(context).copyWith(color: scheme.onSurfaceVariant);
    final selected = _selected == null || _selected! >= widget.days.length ? null : widget.days[_selected!];
    Widget swatch(Color color, String label) => Row(mainAxisSize: MainAxisSize.min, spacing: 4, children: [
          Container(width: 10, height: 10, decoration: ShapeDecoration(color: color, shape: AppShape.xs)),
          Text(label, style: caption),
        ]);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        SizedBox(
          height: 18,
          child: selected == null
              ? Row(spacing: 12, children: [swatch(colors.down, l10n.download), swatch(colors.up, l10n.upload)])
              : Text(
                  '${Format.date(selected.date)}  ↑ ${TrafficText.formatBytes(selected.up)}  ↓ ${TrafficText.formatBytes(selected.down)}',
                  style: caption.copyWith(color: scheme.onSurface, fontFeatures: const [FontFeature.tabularFigures()]),
                ),
        ),
        LayoutBuilder(builder: (context, constraints) {
          final width = constraints.maxWidth;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => _select(d.localPosition, width),
            onHorizontalDragUpdate: (d) => _select(d.localPosition, width),
            onLongPressEnd: (_) => setState(() => _selected = null),
            child: Semantics(
              label: l10n.trafficDailyTitle,
              child: CustomPaint(
                size: Size(width, 180),
                painter: _BarsPainter(
                  days: widget.days,
                  selected: _selected,
                  up: colors.up,
                  down: colors.down,
                  surface: scheme.surfaceContainerLowest,
                  grid: scheme.outlineVariant,
                  label: caption,
                  axisWidth: _axisWidth,
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _BarsPainter extends CustomPainter {
  _BarsPainter({
    required this.days,
    required this.selected,
    required this.up,
    required this.down,
    required this.surface,
    required this.grid,
    required this.label,
    required this.axisWidth,
  });

  final List<TrafficDay> days;
  final int? selected;
  final Color up;
  final Color down;
  final Color surface;
  final Color grid;
  final TextStyle label;
  final double axisWidth;

  static const _bottomAxis = 18.0;
  static const _gap = 2.0;

  void _text(Canvas canvas, String text, Offset at, {TextAlign align = TextAlign.left}) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: label.copyWith(fontSize: 10)),
      textDirection: TextDirection.ltr,
    )..layout();
    var dx = at.dx;
    if (align == TextAlign.right) dx -= painter.width;
    if (align == TextAlign.center) dx -= painter.width / 2;
    painter.paint(canvas, Offset(dx, at.dy - painter.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (days.isEmpty) return;
    final plot = Rect.fromLTRB(axisWidth, 6, size.width, size.height - _bottomAxis);
    final maxValue = days.fold<double>(0, (m, d) => math.max(m, d.total));
    final top = maxValue <= 0 ? 1.0 : maxValue;
    final gridPaint = Paint()
      ..color = grid.withValues(alpha: 0.6)
      ..strokeWidth = 0.5;
    for (final fraction in const [0.0, 0.5, 1.0]) {
      final y = plot.bottom - plot.height * fraction;
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), gridPaint);
      _text(canvas, Format.bytes(top * fraction, digits: fraction == 0 ? 0 : 1), Offset(axisWidth - 6, y),
          align: TextAlign.right);
    }
    final slot = plot.width / days.length;
    final barWidth = math.max(2.0, slot - math.max(_gap, slot * 0.3));
    for (var i = 0; i < days.length; i++) {
      final day = days[i];
      final dim = selected != null && selected != i;
      final left = plot.left + slot * i + (slot - barWidth) / 2;
      final downHeight = plot.height * day.down / top;
      final upHeight = plot.height * day.up / top;
      final both = downHeight > 0 && upHeight > 0;
      // 下载段贴着基线；上传段叠在上面，两段之间留 2px 表面色间隔，顶端圆角 4px
      if (downHeight > 0) {
        final rect = Rect.fromLTWH(left, plot.bottom - downHeight, barWidth, downHeight);
        final radius = Radius.circular(both ? 0 : math.min(4, math.min(barWidth / 2, downHeight)));
        canvas.drawRRect(
          RRect.fromRectAndCorners(rect, topLeft: radius, topRight: radius),
          Paint()..color = dim ? down.withValues(alpha: 0.35) : down,
        );
      }
      if (upHeight > 0) {
        final bottom = plot.bottom - downHeight - (both ? _gap : 0);
        final height = math.max(0.0, upHeight - (both ? _gap : 0));
        if (height > 0) {
          final rect = Rect.fromLTWH(left, bottom - height, barWidth, height);
          final radius = Radius.circular(math.min(4, math.min(barWidth / 2, height)));
          canvas.drawRRect(
            RRect.fromRectAndCorners(rect, topLeft: radius, topRight: radius),
            Paint()..color = dim ? up.withValues(alpha: 0.35) : up,
          );
        }
      }
      if (i % 7 == 0) {
        _text(canvas, '${day.date.month}/${day.date.day}', Offset(plot.left + slot * i + slot / 2, size.height - _bottomAxis / 2),
            align: TextAlign.center);
      }
    }
  }

  @override
  bool shouldRepaint(_BarsPainter old) =>
      old.days != days || old.selected != selected || old.up != up || old.down != down || old.label != label;
}
