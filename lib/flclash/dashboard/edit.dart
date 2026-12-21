// Adapted from FlClash lib/views/dashboard/edit.dart (GPL-3.0)
import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

import '../../l10n/l10n.dart';
import '../ui/ui.dart';
import 'layout.dart';
import 'registry.dart';
import 'style.dart';

// A medium iOS widget's sway in the home screen's edit mode.
const _swayLoop = Duration(milliseconds: 5120);
const _turnsPerLoop = 20;
const _shiftsPerLoop = (x: 19, y: 18);
const _swayPhaseStep = 1.7;
const _swayTurn = 0.0075;
const _swayShift = 0.1;
const _liftGrowth = 0.1;
const _liftReach = 16.0;
const _badgeSpring = SpringDescription(
  mass: 1,
  stiffness: 619.6,
  damping: 44.8,
);
const _badgeSettle = Duration(milliseconds: 360);

class DashboardEditSway extends AnimatedWidget {
  const DashboardEditSway({
    super.key,
    required Animation<double> sway,
    required this.seed,
    this.strength = 1,
    required this.child,
  }) : super(listenable: sway);

  static const loop = _swayLoop;

  final int seed;
  final double strength;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final loop = (listenable as Animation<double>).value * 2 * math.pi;
    final phase = seed * _swayPhaseStep;
    double swing(int perLoop, int turn) =>
        math.sin(loop * perLoop + phase * turn);
    return Transform.translate(
      offset:
          Offset(swing(_shiftsPerLoop.x, 2), swing(_shiftsPerLoop.y, 3)) *
          (_swayShift * strength),
      child: Transform.rotate(
        angle: swing(_turnsPerLoop, 1) * _swayTurn * strength,
        child: child,
      ),
    );
  }
}

/// A block that is no single card passes no [shape] and casts no shadow.
class DashboardEditLift extends StatelessWidget {
  const DashboardEditLift({
    super.key,
    required this.lift,
    required this.shape,
    required this.child,
  });

  final double lift;
  final ShapeBorder? shape;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final shape = this.shape;
    return LayoutBuilder(
      builder: (context, constraints) => Transform.scale(
        scale:
            1 +
            math.min(_liftGrowth, 2 * _liftReach / constraints.maxWidth) * lift,
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            PositionedDirectional(
              start: 0,
              top: DashboardEditBadge.overhang,
              end: DashboardEditBadge.overhang,
              bottom: 0,
              child: DecoratedBox(
                decoration: shape == null || lift == 0
                    ? const BoxDecoration()
                    : ShapeDecoration(
                        shape: shape,
                        shadows: [
                          for (final shadow in DashboardShadows.e2(context))
                            shadow.copyWith(
                              color: shadow.color.withValues(
                                alpha: shadow.color.a * lift,
                              ),
                            ),
                        ],
                      ),
              ),
            ),
            child,
          ],
        ),
      ),
    );
  }
}

class DashboardEditSectionLabel extends StatelessWidget {
  const DashboardEditSectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 10),
      child: Text(
        text,
        style: AppTextStyle.footnote
            .of(context, emphasized: true)
            .copyWith(color: context.colorScheme.onSurfaceVariant),
      ),
    );
  }
}

class DashboardEditRow extends StatelessWidget {
  const DashboardEditRow({super.key, required this.item, required this.onAdd});

  static const height = 64.0;
  static const gap = 8.0;

  final DashboardCardSpec item;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final colors = DashboardColors.of(context);
    final label = item.title(context);
    final description = item.description?.call(context);
    return Semantics(
      button: true,
      label: context.l10n.dashAddCard(label),
      onTap: onAdd,
      excludeSemantics: true,
      child: PressSurface(
        fill: colors.card,
        shape: AppShape.all(DashboardCorner.mobileBlock),
        minimum: const BoxConstraints(minHeight: height),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        onPressed: onAdd,
        child: Row(
          spacing: 12,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: ShapeDecoration(
                color: colors.tone,
                shape: AppShape.all(DashboardCorner.badge),
              ),
              child: Center(
                child: GlyphIcon(
                  item.glyph,
                  size: 20,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyle.subheadline.of(
                      context,
                      emphasized: true,
                    ),
                  ),
                  if (description != null)
                    Text(
                      description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DashboardText.label(context),
                    ),
                ],
              ),
            ),
            Container(
              width: 32,
              height: 32,
              decoration: ShapeDecoration(
                color: colors.tone,
                shape: AppShape.circle,
              ),
              child: Center(
                child: GlyphIcon(
                  AppGlyphs.add,
                  size: 16,
                  color: colorScheme.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showDashboardEditorSheet(BuildContext context, Widget sheet) {
  final density = DashboardDensityScope.of(context);
  final scale = DashboardDensityScope.scaleOf(context);
  return showSheet<void>(
    context: context,
    props: SheetProps(
      backgroundColor: DashboardColors.of(context).page,
      sideMaxWidth: 400,
    ),
    builder: (_) =>
        DashboardDensityScope(density: density, scale: scale, child: sheet),
  );
}

class DashboardEditBadge extends StatelessWidget {
  const DashboardEditBadge({
    super.key,
    required this.glyph,
    required this.tooltip,
    this.color,
    this.alignment = AlignmentDirectional.topEnd,
    required this.onPressed,
  });

  static const size = 44.0;
  static const overhang = 6.0;
  static const _disc = 26.0;

  static const room = EdgeInsetsDirectional.only(top: overhang, end: overhang);

  final Glyph glyph;
  final String tooltip;
  final Color? color;

  /// Where the disc sits in the badge's tap target.
  final AlignmentGeometry alignment;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final fill = SurfaceLevel.floatingOf(colorScheme).colorOf(colorScheme);
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        onTap: onPressed,
        excludeSemantics: true,
        child: SizedBox.square(
          dimension: size,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onPressed,
            child: Container(
              alignment: alignment,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.01, end: 1),
                duration: context.motionDuration(_badgeSettle),
                curve: const _BadgeCurve(),
                builder: (_, scale, child) =>
                    Transform.scale(scale: scale, child: child),
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    color: fill,
                    shape: AppShape.circle,
                    shadows: DashboardShadows.e1(context),
                  ),
                  child: PressSurface(
                    fill: fill,
                    shape: AppShape.circle,
                    minimum: const BoxConstraints.tightFor(
                      width: _disc,
                      height: _disc,
                    ),
                    onPressed: onPressed,
                    child: Center(
                      child: GlyphIcon(
                        glyph,
                        size: 15,
                        color: color ?? colorScheme.onSurface,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BadgeCurve extends Curve {
  const _BadgeCurve();

  static final _spring = SpringSimulation(_badgeSpring, 0, 1, 0);

  @override
  double transformInternal(double t) => _spring.x(
    t * _badgeSettle.inMicroseconds / Duration.microsecondsPerSecond,
  );
}
