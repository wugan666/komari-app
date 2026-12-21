// Adapted from FlClash lib/views/dashboard/layout.dart (GPL-3.0)
//
// The fixed desktop row heights are gone: every card here is as tall as its
// content, and the cards of one grid row stretch to the tallest of them.
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

const _minDesktopWidth = 640.0;
const _minStandardWidth = 1040.0;
const _minStandardHeight = 824.0;
const _desktopMaxWidth = 1480.0;

/// How many grid units one row holds: two on a phone, four on a tablet.
int dashboardColumnsOf(double width) => width < _minDesktopWidth ? 2 : 4;

/// The page inset at each side of the cards, centering them on a wide window.
double dashboardSideOf(double width) => width < _minDesktopWidth
    ? 16
    : math.max(24, (width - _desktopMaxWidth) / 2);

/// [compact] shrinks type and padding a step.
enum DashboardDensity {
  standard,
  compact,
  mobile;

  bool get isDesktop => this != mobile;

  bool get isCompact => this == compact;

  static DashboardDensity of(Size size) {
    if (size.width < _minDesktopWidth) {
      return mobile;
    }
    return size.width < _minStandardWidth || size.height < _minStandardHeight
        ? compact
        : standard;
  }
}

/// Every fixed size on the dashboard grows by [scale] so its text fits.
class DashboardDensityScope extends InheritedWidget {
  const DashboardDensityScope({
    super.key,
    required this.density,
    required this.scale,
    required super.child,
  });

  final DashboardDensity density;
  final double scale;

  static DashboardDensityScope? _of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DashboardDensityScope>();

  static DashboardDensity of(BuildContext context) =>
      _of(context)?.density ?? DashboardDensity.mobile;

  static double scaleOf(BuildContext context) => _of(context)?.scale ?? 1;

  @override
  bool updateShouldNotify(DashboardDensityScope oldWidget) =>
      density != oldWidget.density || scale != oldWidget.scale;
}
