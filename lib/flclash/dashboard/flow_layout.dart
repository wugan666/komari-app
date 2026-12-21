// Adapted from FlClash lib/views/dashboard/flow_layout.dart (GPL-3.0)
//
// FlClash lays its cards out either at their own height in one column or at
// fixed row heights in two; here each card is measured at its own width and
// every card of a row stretches to the row's tallest. A card travelling to a
// new place keeps the size of the place it is going to.
import 'dart:ui' show lerpDouble;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'grid.dart';

class _ParentData extends ContainerBoxParentData<RenderBox> {
  String? card;
  int span = 1;

  /// The card's own height at its width.
  double natural = 0;
  Rect? from;
  Rect? to;

  /// Where the card was last drawn, from which it sets out for a new place.
  Rect? shown;
}

class DashboardFlowChild extends ParentDataWidget<_ParentData> {
  const DashboardFlowChild({
    super.key,
    required this.card,
    required this.span,
    required super.child,
  });

  final String card;
  final int span;

  @override
  void applyParentData(RenderObject renderObject) {
    final data = renderObject.parentData! as _ParentData;
    if (data.card != card || data.span != span) {
      data.card = card;
      data.span = span;
      renderObject.parent?.markNeedsLayout();
    }
  }

  @override
  Type get debugTypicalAncestorWidgetClass => DashboardFlowLayout;
}

class DashboardFlowLayout extends MultiChildRenderObjectWidget {
  const DashboardFlowLayout({
    super.key,
    required this.columns,
    required this.gap,
    required this.moves,
    required this.move,
    required this.held,
    required this.heldFrom,
    required this.heldOffset,
    required this.raised,
    required super.children,
  });

  final int columns;
  final double gap;
  final int moves;
  final Animation<double> move;
  final String? held;
  final Rect heldFrom;
  final ValueListenable<Offset> heldOffset;
  final String? raised;

  @override
  RenderDashboardFlow createRenderObject(BuildContext context) {
    final flow = RenderDashboardFlow(move: move, heldOffset: heldOffset);
    updateRenderObject(context, flow);
    return flow;
  }

  @override
  void updateRenderObject(
    BuildContext context,
    RenderDashboardFlow renderObject,
  ) {
    renderObject
      ..columns = columns
      ..gap = gap
      ..moves = moves
      ..held = held
      ..heldFrom = heldFrom
      ..raised = raised
      ..textDirection = Directionality.of(context)
      ..markNeedsLayout();
  }
}

/// Lays the cards out by [dashboardFlowLayout] and, when the order changes,
/// draws each on its way from where it stood: the cards are placed as they
/// are painted.
class RenderDashboardFlow extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _ParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _ParentData> {
  RenderDashboardFlow({
    required Animation<double> move,
    required ValueListenable<Offset> heldOffset,
  }) : _move = move,
       _heldOffset = heldOffset;

  final Animation<double> _move;
  final ValueListenable<Offset> _heldOffset;

  var columns = 2;
  var gap = 0.0;
  var moves = 0;
  String? held;
  var heldFrom = Rect.zero;
  String? raised;
  var textDirection = TextDirection.ltr;

  int? _laidMoves;
  var _fromHeight = 0.0;
  var _shownHeight = 0.0;

  /// The height the cards take once they have arrived.
  var targetHeight = 0.0;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _ParentData) {
      child.parentData = _ParentData();
    }
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _move.addListener(markNeedsLayout);
    _heldOffset.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _move.removeListener(markNeedsLayout);
    _heldOffset.removeListener(markNeedsPaint);
    super.detach();
  }

  _ParentData _dataOf(RenderBox child) => child.parentData! as _ParentData;

  RenderBox? _childOf(String card) {
    for (var child = firstChild; child != null; child = childAfter(child)) {
      if (_dataOf(child).card == card) {
        return child;
      }
    }
    return null;
  }

  /// An offset on screen as one from the start edge, and back.
  Offset fromStart(Offset offset) => textDirection == TextDirection.rtl
      ? Offset(-offset.dx, offset.dy)
      : offset;

  /// A rect measured from the start edge as one measured from the left.
  Rect visual(Rect rect) => textDirection == TextDirection.rtl
      ? Rect.fromLTWH(
          size.width - rect.right,
          rect.top,
          rect.width,
          rect.height,
        )
      : rect;

  Rect? targetOf(String card) {
    final child = _childOf(card);
    return child == null ? null : _dataOf(child).to;
  }

  Rect? shownOf(String card) {
    final child = _childOf(card);
    return child == null ? null : _dataOf(child).shown;
  }

  /// The card's own height at its width, as last measured.
  double heightOf(String card) {
    final child = _childOf(card);
    return child == null ? 0 : _dataOf(child).natural;
  }

  int spanOf(String card) {
    final child = _childOf(card);
    return child == null ? 1 : _dataOf(child).span;
  }

  @override
  void performLayout() {
    final width = constraints.maxWidth;
    final moving = _laidMoves != null && _laidMoves != moves;
    _laidMoves = moves;
    final t = _move.value;
    final children = <String, RenderBox>{};
    for (var child = firstChild; child != null; child = childAfter(child)) {
      final data = _dataOf(child);
      children[data.card!] = child;
      final cardWidth = dashboardSpanWidth(
        width,
        columns: columns,
        gap: gap,
        span: data.span,
      );
      child.layout(
        BoxConstraints.tightFor(width: cardWidth),
        parentUsesSize: true,
      );
      data.natural = child.size.height;
    }
    final layout = dashboardFlowLayout(
      children.keys,
      width: width,
      gap: gap,
      columns: columns,
      spanOf: (card) => _dataOf(children[card]!).span,
      heightOf: (card) => _dataOf(children[card]!).natural,
    );
    for (final MapEntry(key: card, value: child) in children.entries) {
      final data = _dataOf(child);
      final target = layout.rects[card]!;
      if (moving) {
        data.from = data.shown ?? target;
      } else if (data.to != target) {
        data.from = target;
      }
      data.to = target;
      if (card != held) {
        data.shown = Rect.lerp(data.from, target, t);
      }
      final size = card == held ? heldFrom.size : target.size;
      if (child.size != size) {
        child.layout(BoxConstraints.tight(size), parentUsesSize: true);
      }
    }
    if (moving) {
      _fromHeight = _shownHeight;
    } else if (targetHeight != layout.height) {
      _fromHeight = layout.height;
    }
    targetHeight = layout.height;
    _shownHeight = lerpDouble(_fromHeight, targetHeight, t)!;
    size = constraints.constrain(Size(width, _shownHeight));
  }

  Offset _placeOf(RenderBox child) {
    final data = _dataOf(child);
    if (data.card == held) {
      data.shown = heldFrom.shift(fromStart(_heldOffset.value));
    }
    final shown = data.shown ?? Rect.zero;
    // Drawn at the size of its new place, so only its corner travels.
    return visual(shown.topLeft & child.size).topLeft;
  }

  Iterable<RenderBox> get _paintOrder sync* {
    RenderBox? top;
    for (var child = firstChild; child != null; child = childAfter(child)) {
      if (_dataOf(child).card == raised) {
        top = child;
      } else {
        yield child;
      }
    }
    if (top != null) {
      yield top;
    }
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    for (final child in _paintOrder) {
      context.paintChild(child, offset + _placeOf(child));
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    for (final child in _paintOrder.toList().reversed) {
      final hit = result.addWithPaintOffset(
        offset: _placeOf(child),
        position: position,
        hitTest: (result, position) =>
            child.hitTest(result, position: position),
      );
      if (hit) {
        return true;
      }
    }
    return false;
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    final place = _placeOf(child);
    transform.translateByDouble(place.dx, place.dy, 0, 1);
  }
}
