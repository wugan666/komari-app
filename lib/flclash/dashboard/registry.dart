// Adapted from FlClash lib/views/dashboard/widget_registry.dart (GPL-3.0)
//
// FlClash names its cards in an enum and switches on it for each property;
// here a page hands the dashboard a list of specs instead, so any page can
// keep a dashboard of its own.
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:prism_ui/icons/icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// How much of a row a card takes: one grid unit, two, or the whole row. A
/// phone row holds two units and a tablet's four.
enum DashboardCardSize {
  small,
  medium,
  large;

  int spanOf(int columns) => switch (this) {
    small => 1,
    medium => math.min(2, columns),
    large => columns,
  };

  static DashboardCardSize? parse(Object? name) {
    for (final size in values) {
      if (size.name == name) return size;
    }
    return null;
  }
}

typedef DashboardCardBuilder =
    Widget Function(BuildContext context, DashboardCardSize size);

/// One card a dashboard can show.
class DashboardCardSpec {
  const DashboardCardSpec({
    required this.id,
    required this.title,
    required this.glyph,
    this.description,
    this.sizes = DashboardCardSize.values,
    this.defaultSize = DashboardCardSize.medium,
    this.removable = true,
    required this.builder,
  });

  /// Saved in the layout, so it never changes once shipped.
  final String id;
  final String Function(BuildContext context) title;
  final String? Function(BuildContext context)? description;
  final Glyph glyph;

  /// The sizes an edit cycles through, smallest first.
  final List<DashboardCardSize> sizes;
  final DashboardCardSize defaultSize;
  final bool removable;
  final DashboardCardBuilder builder;

  DashboardCardSize fit(DashboardCardSize? size) =>
      size != null && sizes.contains(size) ? size : defaultSize;

  /// The size after [size] in [sizes], round to the first.
  DashboardCardSize nextSize(DashboardCardSize size) {
    final index = sizes.indexOf(size);
    return sizes[(index + 1) % sizes.length];
  }
}

/// A card on the dashboard and the size it is shown at.
@immutable
class DashboardSlot {
  const DashboardSlot(this.id, this.size);

  final String id;
  final DashboardCardSize size;

  Map<String, Object> toJson() => {'id': id, 'size': size.name};

  @override
  bool operator ==(Object other) =>
      other is DashboardSlot && other.id == id && other.size == size;

  @override
  int get hashCode => Object.hash(id, size);
}

/// The cards a dashboard shows and their order, kept in the preferences under
/// `dashboard.layout.<scope>`.
abstract final class DashboardLayoutStore {
  static String keyOf(String scope) => 'dashboard.layout.$scope';

  /// The saved slots of [scope], dropping cards no spec names any more; null
  /// when nothing was saved.
  static List<DashboardSlot>? load(
    SharedPreferences prefs,
    String scope,
    Map<String, DashboardCardSpec> specs,
  ) {
    final raw = prefs.getString(keyOf(scope));
    if (raw == null) return null;
    try {
      final list = jsonDecode(raw);
      if (list is! List) return null;
      final seen = <String>{};
      return [
        for (final item in list)
          if (item is Map &&
              specs[item['id']] != null &&
              seen.add(item['id'] as String))
            DashboardSlot(
              item['id'] as String,
              specs[item['id']]!.fit(DashboardCardSize.parse(item['size'])),
            ),
      ];
    } catch (_) {
      return null;
    }
  }

  static Future<void> save(
    SharedPreferences prefs,
    String scope,
    List<DashboardSlot> slots,
  ) => prefs.setString(
    keyOf(scope),
    jsonEncode([for (final slot in slots) slot.toJson()]),
  );

  static Future<void> clear(SharedPreferences prefs, String scope) =>
      prefs.remove(keyOf(scope));
}
