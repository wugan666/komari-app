// Adapted from FlClash lib/views/dashboard/widgets/card.dart (GPL-3.0)
//
// The text measuring that went through FlClash's global state uses a
// TextPainter here; the switch rows and the M3 shape badges are left out.
import 'dart:math' as math;
import 'dart:ui' show ClipOp;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../ui/ui.dart';
import 'layout.dart';
import 'style.dart';

EdgeInsets dashboardCardPadding(DashboardDensity density) => switch (density) {
  DashboardDensity.standard => LargeCardInsets.wide,
  DashboardDensity.compact => const EdgeInsets.symmetric(
    horizontal: 20,
    vertical: 16,
  ),
  DashboardDensity.mobile => LargeCardInsets.narrow,
};

double dashboardCardRadius(DashboardDensity density) => density.isDesktop
    ? DashboardCorner.desktopCard
    : DashboardCorner.mobileCard;

class DashboardCard extends StatelessWidget {
  const DashboardCard({
    super.key,
    this.padding,
    this.onTap,
    this.semanticLabel,
    this.clipBehavior = Clip.none,
    this.side = BorderSide.none,
    this.color,
    required this.child,
  });

  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final String? semanticLabel;

  /// Drawn over the content, which may bleed to the card's edge.
  final BorderSide side;

  /// Off by default so a control swelling under an [ElasticPress] can paint
  /// past the card's edge; only a card whose own content bleeds clips.
  final Clip clipBehavior;

  /// The card's fill in place of [DashboardColors.card].
  final Color? color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final density = DashboardDensityScope.of(context);
    final shape = AppShape.all(dashboardCardRadius(density));
    final content = RepaintBoundary(
      child: Padding(
        padding: padding ?? dashboardCardPadding(density),
        child: child,
      ),
    );
    final onTap = this.onTap;
    final color = this.color ?? DashboardColors.of(context).card;
    final card = Container(
      clipBehavior: clipBehavior,
      decoration: ShapeDecoration(color: color, shape: shape),
      foregroundDecoration: side == BorderSide.none
          ? null
          : ShapeDecoration(shape: shape.copyWith(side: side)),
      child: onTap == null
          ? content
          : PressSurface(
              fill: Colors.transparent,
              shape: shape,
              onPressed: onTap,
              childFills: true,
              child: Semantics(label: semanticLabel, child: content),
            ),
    );
    final shadowed = CustomPaint(
      painter: _CardShadowPainter(
        shape: shape,
        shadows: DashboardShadows.e1(context),
        opaque: color.a == 1,
        textDirection: Directionality.of(context),
      ),
      child: card,
    );
    if (onTap != null) {
      return shadowed;
    }
    return Semantics(container: true, label: semanticLabel, child: shadowed);
  }
}

/// Casts [shadows] as [ShapeDecoration] does but skips what an [opaque] card
/// hides: Impeller shades all of a blurred superellipse's bounds.
class _CardShadowPainter extends CustomPainter {
  const _CardShadowPainter({
    required this.shape,
    required this.shadows,
    required this.opaque,
    required this.textDirection,
  });

  static const _fillRim = 1.0;

  final RoundedSuperellipseBorder shape;
  final List<BoxShadow> shadows;
  final bool opaque;
  final TextDirection textDirection;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.save();
    if (opaque) {
      final inset = _straightFrom(rect);
      if (inset != null) {
        canvas
          ..clipRect(
            Rect.fromLTRB(
              inset,
              _fillRim,
              size.width - inset,
              size.height - _fillRim,
            ),
            clipOp: ClipOp.difference,
          )
          ..clipRect(
            Rect.fromLTRB(
              _fillRim,
              inset,
              size.width - _fillRim,
              size.height - inset,
            ),
            clipOp: ClipOp.difference,
          );
      }
    }
    for (final shadow in shadows) {
      shape.paintInterior(
        canvas,
        rect.shift(shadow.offset).inflate(shadow.spreadRadius),
        shadow.toPaint(),
        textDirection: textDirection,
      );
    }
    canvas.restore();
  }

  /// Where the clip may start from a corner, clear of the fill's rim; null
  /// when the card is too small to hide any shadow.
  double? _straightFrom(Rect rect) {
    final outline = shape.borderRadius
        .resolve(textDirection)
        .toRSuperellipse(rect);
    final half = rect.shortestSide / 2;
    var outside = 0.0;
    var inside = half;
    if (!outline.contains(Offset(inside, _fillRim))) {
      return null;
    }
    while (inside - outside > 0.25) {
      final middle = (outside + inside) / 2;
      if (outline.contains(Offset(middle, _fillRim))) {
        inside = middle;
      } else {
        outside = middle;
      }
    }
    final from = inside + _fillRim;
    return from < half ? from : null;
  }

  @override
  bool shouldRepaint(_CardShadowPainter oldDelegate) =>
      oldDelegate.shape != shape ||
      !listEquals(oldDelegate.shadows, shadows) ||
      oldDelegate.opaque != opaque ||
      oldDelegate.textDirection != textDirection;
}

class DashboardCardHeader extends StatelessWidget {
  const DashboardCardHeader({
    super.key,
    this.glyph,
    this.glyphColor,
    required this.title,
    this.leading = const [],
    this.trailing = const [],
    this.chevron = false,
    this.scalesDown = false,
  });

  static const height = 24.0;
  static const glyphSize = 18.0;

  final Glyph? glyph;
  final Color? glyphColor;
  final String title;

  /// Sits right after the title, before the space that pushes [trailing] out.
  final List<Widget> leading;
  final List<Widget> trailing;
  final bool chevron;

  /// A title and [leading] too wide for the row shrink together, where
  /// otherwise the title alone is cut short.
  final bool scalesDown;

  @override
  Widget build(BuildContext context) {
    final mobile = !DashboardDensityScope.of(context).isDesktop;
    final scale = DashboardDensityScope.scaleOf(context);
    final colorScheme = context.colorScheme;
    final iconColor = glyphColor ?? colorScheme.onSurfaceVariant;
    final style = mobile
        ? DashboardText.mobileCardTitle(context)
        : DashboardText.cardTitle(context);
    final end = [
      ...trailing,
      if (chevron)
        GlyphIcon(
          AppGlyphs.chevronForward,
          size: 18,
          color: colorScheme.onSurfaceVariant,
        ),
    ];
    Widget start = Row(
      mainAxisSize: scalesDown ? MainAxisSize.min : MainAxisSize.max,
      spacing: 8,
      children: [
        Flexible(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        ),
        ...leading,
      ],
    );
    if (scalesDown) {
      start = FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: start,
      );
    }
    return SizedBox(
      height: (mobile ? 26 : height) * scale,
      child: Row(
        spacing: 8,
        children: [
          if (glyph case final glyph?)
            GlyphIcon(glyph, size: glyphSize, color: iconColor),
          Expanded(
            child: end.isEmpty
                ? start
                : DashboardCappedRow(
                    start: start,
                    end: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 8,
                      children: end,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// Cut short past [_minScale]: an IPv6 address shrunk any further is unreadable.
class DashboardFitText extends StatelessWidget {
  const DashboardFitText(this.text, {super.key, required this.style});

  static const _minScale = 0.75;

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: text, style: style),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: 1,
        )..layout();
        final width = painter.width;
        painter.dispose();
        if (width * _minScale <= constraints.maxWidth) {
          return FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(text, maxLines: 1, style: style),
          );
        }
        return TooltipText(
          text: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        );
      },
    );
  }
}

/// Lays [end] out first at its own width, up to [share] of the row and scaled
/// down past that, so long translations or large text never overflow; [start]
/// takes what is left.
class DashboardCappedRow extends StatelessWidget {
  const DashboardCappedRow({
    super.key,
    required this.start,
    required this.end,
    this.share = 0.5,
    this.spacing = 8,
  });

  final Widget start;
  final Widget end;
  final double share;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => Row(
        spacing: spacing,
        children: [
          Expanded(child: start),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: math.max(0, constraints.maxWidth - spacing) * share,
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerEnd,
              child: SizedBox(
                height: constraints.hasBoundedHeight
                    ? constraints.maxHeight
                    : null,
                child: end,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum DashboardChipTone { idle, ok, warn, error }

class DashboardChip extends StatelessWidget {
  const DashboardChip({
    super.key,
    required this.label,
    this.tone = DashboardChipTone.idle,
    this.dot = false,
    this.large = false,
  });

  final String label;
  final DashboardChipTone tone;
  final bool dot;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final colors = DashboardColors.of(context);
    final (background, foreground) = switch (tone) {
      DashboardChipTone.idle => (colors.tone, colorScheme.onSurfaceVariant),
      DashboardChipTone.ok => (colors.okFill, colors.onOkFill),
      DashboardChipTone.warn => (colors.warnFill, colors.onWarnFill),
      DashboardChipTone.error => (
        colorScheme.errorFill,
        colorScheme.onErrorFill,
      ),
    };
    return Container(
      height: large ? 28 : 22,
      padding: EdgeInsets.symmetric(horizontal: large ? 12 : 8),
      decoration: ShapeDecoration(color: background, shape: AppShape.full),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          if (dot)
            DecoratedBox(
              decoration: ShapeDecoration(
                color: foreground,
                shape: AppShape.circle,
              ),
              child: const SizedBox.square(dimension: 6),
            ),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyle.caption1
                  .of(context, emphasized: true)
                  .toTabular
                  .copyWith(color: foreground),
            ),
          ),
        ],
      ),
    );
  }
}

/// A block inside a card, one tone off the card itself.
class DashboardBlock extends StatelessWidget {
  const DashboardBlock({
    super.key,
    required this.radius,
    this.color,
    this.padding = EdgeInsets.zero,
    this.onTap,
    this.semanticLabel,
    required this.child,
  });

  final double radius;
  final Color? color;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final String? semanticLabel;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final shape = AppShape.all(radius);
    final content = Padding(padding: padding, child: child);
    final fill = color ?? DashboardColors.of(context).tone;
    final onTap = this.onTap;
    if (onTap == null) {
      return DecoratedBox(
        decoration: ShapeDecoration(color: fill, shape: shape),
        child: content,
      );
    }
    return PressSurface(
      fill: fill,
      shape: shape,
      onPressed: onTap,
      childFills: true,
      child: Semantics(label: semanticLabel, child: content),
    );
  }
}

/// The last [height] dp of a list that runs past its card fade out instead of
/// showing a scroll bar.
class DashboardFadeOut extends StatelessWidget {
  const DashboardFadeOut({super.key, required this.child});

  static const height = 44.0;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (bounds) {
        final stop = bounds.height <= 0
            ? 1.0
            : ((bounds.height - height) / bounds.height).clamp(0.0, 1.0);
        return LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Colors.black, Colors.black, Colors.transparent],
          stops: [0, stop, 1],
        ).createShader(bounds);
      },
      child: ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
        child: child,
      ),
    );
  }
}

class DashboardIconButton extends StatelessWidget {
  const DashboardIconButton({
    super.key,
    required this.glyph,
    required this.tooltip,
    required this.onPressed,
  });

  static const size = 32.0;
  static const glyphSize = 18.0;

  final Glyph glyph;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    // A 24 tall card header would otherwise squeeze the circle into a pill.
    return SizedBox(
      width: size,
      child: OverflowBox(
        fit: OverflowBoxFit.deferToChild,
        minHeight: size,
        maxHeight: size,
        child: IconButton(
          tooltip: tooltip,
          padding: EdgeInsets.zero,
          iconSize: glyphSize,
          style: ButtonStyle.from(
            minimumSize: const Size.square(size),
            fixedSize: const Size.square(size),
            tapTargetSize: TapTargetSize.shrinkWrap,
            foregroundColor: context.colorScheme.onSurfaceVariant,
          ),
          onPressed: onPressed,
          icon: GlyphIcon(glyph, size: glyphSize),
        ),
      ),
    );
  }
}

class DashboardSwitch extends StatelessWidget {
  const DashboardSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.semanticLabel,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? semanticLabel;

  /// A switch lays out past its track, which would set every row's height.
  static const trackWidth = Switch.trackWidth;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: trackWidth,
      height: Switch.trackHeight,
      child: OverflowBox(
        maxWidth: double.infinity,
        maxHeight: double.infinity,
        child: Switch(
          value: value,
          onChanged: onChanged,
          semanticLabel: semanticLabel,
        ),
      ),
    );
  }
}

/// A pill track filled to [value], in [color] or the usage color of the share.
class DashboardUsageBar extends StatelessWidget {
  const DashboardUsageBar({
    super.key,
    required this.value,
    this.color,
    this.height = 6,
  });

  final double value;
  final Color? color;
  final double height;

  @override
  Widget build(BuildContext context) {
    final colors = DashboardColors.of(context);
    final value = this.value.isFinite ? this.value.clamp(0.0, 1.0) : 0.0;
    final fill = color ?? colors.usage(context, value);
    return ClipRSuperellipse(
      borderRadius: AppRadius.full,
      child: SizedBox(
        height: height,
        child: ColoredBox(
          color: colors.track,
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: value),
            duration: context.motionDuration(commonDuration),
            curve: Easing.standard,
            builder: (context, value, _) => FractionallySizedBox(
              alignment: AlignmentDirectional.centerStart,
              widthFactor: value == 0 ? 0 : math.max(value, 0.02),
              child: ColoredBox(color: fill),
            ),
          ),
        ),
      ),
    );
  }
}
