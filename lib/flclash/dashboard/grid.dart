// Adapted from FlClash lib/views/dashboard/grid.dart (GPL-3.0)
//
// FlClash's grid pairs half-row cards in two columns; this one packs cards of
// one, two or all units into rows of [columns] units the same way.
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// The rows of the grid. A card goes into the earliest row that still has
/// room for it, whatever rows lie between, else it starts a row of its own.
List<List<String>> dashboardFlowRows(
  Iterable<String> cards, {
  required int columns,
  required int Function(String card) spanOf,
}) {
  final rows = <List<String>>[];
  final room = <int>[];
  for (final card in cards) {
    final span = spanOf(card).clamp(1, columns);
    var placed = false;
    for (var index = 0; index < rows.length; index++) {
      if (room[index] >= span) {
        rows[index].add(card);
        room[index] -= span;
        placed = true;
        break;
      }
    }
    if (!placed) {
      rows.add([card]);
      room.add(columns - span);
    }
  }
  return rows;
}

/// The width of [span] units of a row [width] wide.
double dashboardSpanWidth(
  double width, {
  required int columns,
  required double gap,
  required int span,
}) {
  final unit = (width - gap * (columns - 1)) / columns;
  final units = span.clamp(1, columns);
  return unit * units + gap * (units - 1);
}

/// Where the cards go, measured from the start edge: the rows of
/// [dashboardFlowRows], each as tall as its tallest card.
({Map<String, Rect> rects, double height}) dashboardFlowLayout(
  Iterable<String> cards, {
  required double width,
  required double gap,
  required int columns,
  required int Function(String card) spanOf,
  required double Function(String card) heightOf,
}) {
  final rects = <String, Rect>{};
  final rows = dashboardFlowRows(cards, columns: columns, spanOf: spanOf);
  var top = 0.0;
  for (final row in rows) {
    final height = row.map(heightOf).reduce(math.max);
    var start = 0.0;
    for (final card in row) {
      final cardWidth = dashboardSpanWidth(
        width,
        columns: columns,
        gap: gap,
        span: spanOf(card),
      );
      rects[card] = Rect.fromLTWH(start, top, cardWidth, height);
      start += cardWidth + gap;
    }
    top += height + gap;
  }
  return (rects: rects, height: math.max(0, top - gap));
}
