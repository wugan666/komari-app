// Adapted from FlClash lib/views/dashboard/flow.dart (GPL-3.0)
//
// Changes: the cards are the specs a page registers, not FlClash's enum, and
// the layout goes back to the page through [DashboardFlow.onChanged] instead
// of FlClash's settings provider. Cards come in sizes, and an edit adds a
// badge that steps a card through them.
import 'dart:async';
import 'dart:ui' show lerpDouble;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../../l10n/l10n.dart';
import '../ui/ui.dart';
import 'card.dart';
import 'edit.dart';
import 'flow_layout.dart';
import 'grid.dart';
import 'layout.dart';
import 'registry.dart';

// The iOS home screen's edit mode.
const _touchLiftDelay = Duration(milliseconds: 100);
const _makeWayDelay = Duration(milliseconds: 150);
const _makeWaySpring = SpringDescription(
  mass: 1,
  stiffness: 168.21,
  damping: 22.05,
);
const _roomWait = Duration(milliseconds: 260);
const _presenceDuration = Duration(milliseconds: 200);
const _liftDuration = Duration(milliseconds: 200);
const _collapseDuration = Duration(milliseconds: 250);
const _appearScale = 0.92;
const _addableTop = 14.0;
// A card a row wide sways less, so its ends travel no further than a small
// card's.
const _wideCardSway = 0.5;
const _directDragKinds = {PointerDeviceKind.mouse, PointerDeviceKind.trackpad};

// The pace Flutter's own reorderable lists scroll at.
const _autoScrollVelocity = 50.0;

typedef DashboardFlowCardBuilder =
    Widget Function(
      DashboardCardSpec spec,
      DashboardCardSize size, {
      required bool editing,
    });

/// The saved cards in rows of [columns] units, each card as tall as the
/// tallest of its row. An edit keeps them where they stand: each sways, a
/// removable one wears a remove badge, one with more than one size a resize
/// badge, and a held card drags to a new place while the others close up
/// around the room it leaves.
class DashboardFlow extends StatefulWidget {
  const DashboardFlow({
    super.key,
    required this.slots,
    required this.specs,
    required this.columns,
    required this.gap,
    required this.editing,
    required this.revealPadding,
    required this.cardBuilder,
    required this.onChanged,
    required this.onDone,
  });

  final List<DashboardSlot> slots;

  /// Every card the page offers, in the order the editor lists them.
  final List<DashboardCardSpec> specs;
  final int columns;
  final double gap;
  final bool editing;

  /// What floats over the viewport's edges, kept clear of an added card.
  final EdgeInsets revealPadding;

  /// The card under a key that lasts, so it keeps its state as it moves.
  final DashboardFlowCardBuilder cardBuilder;
  final ValueChanged<List<DashboardSlot>> onChanged;
  final VoidCallback onDone;

  @override
  State<DashboardFlow> createState() => _DashboardFlowState();
}

class _DashboardFlowState extends State<DashboardFlow>
    with TickerProviderStateMixin {
  late final _sway = AnimationController(
    vsync: this,
    duration: DashboardEditSway.loop,
  );
  late final _move = AnimationController.unbounded(vsync: this, value: 1);
  late final _mouseDrag = ImmediateMultiDragGestureRecognizer(debugOwner: this)
    ..onStart = _lift;
  late final _touchDrag = DelayedMultiDragGestureRecognizer(
    delay: _touchLiftDelay,
    debugOwner: this,
  )..onStart = _lift;
  final _flow = GlobalKey();
  final _heldOffset = ValueNotifier(Offset.zero);

  late var _specs = _specsOf(widget.specs);
  late var _cards = [for (final slot in widget.slots) slot.id];
  late var _sizes = {for (final slot in widget.slots) slot.id: slot.size};
  final _leaving = <String>{};
  final _entering = <String>{};
  final _collapsing = <String>{};

  /// Counts the changes of order the cards travel for, where any other
  /// change of place is taken at once.
  var _moves = 0;

  String? _pressed;
  String? _held;

  /// Drawn over the others: the held card, and the last one let go while it
  /// flies to its place.
  String? _raised;
  var _heldFrom = Rect.zero;
  var _orderBefore = const <String>[];

  /// The order the held card hangs over, taken once it has hung there for
  /// [_makeWayDelay].
  List<String>? _aimed;
  Timer? _makeWay;
  var _grabbedAt = Offset.zero;
  var _pointer = Offset.zero;
  var _grabbedPixels = 0.0;
  ScrollPosition? _position;
  EdgeDraggingAutoScroller? _scroller;
  VoidCallback? _followRoom;

  static Map<String, DashboardCardSpec> _specsOf(
    List<DashboardCardSpec> specs,
  ) => {for (final spec in specs) spec.id: spec};

  List<String> get _shown => [
    for (final card in _cards)
      if (!_leaving.contains(card)) card,
  ];

  DashboardCardSize _sizeOf(String card) =>
      _sizes[card] ?? _specs[card]?.defaultSize ?? DashboardCardSize.medium;

  int _spanOf(String card) => _sizeOf(card).spanOf(widget.columns);

  List<DashboardSlot> get _shownSlots => [
    for (final card in _shown) DashboardSlot(card, _sizeOf(card)),
  ];

  RenderDashboardFlow? get _box {
    final box = _flow.currentContext?.findRenderObject();
    return box is RenderDashboardFlow && box.hasSize ? box : null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _touchDrag.gestureSettings = MediaQuery.maybeGestureSettingsOf(context);
    _mouseDrag.gestureSettings = _touchDrag.gestureSettings;
    _syncSway();
  }

  @override
  void didUpdateWidget(DashboardFlow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.specs, widget.specs)) {
      _specs = _specsOf(widget.specs);
    }
    if (!widget.editing || !listEquals(widget.slots, _shownSlots)) {
      _release(keep: false);
      _cards = [for (final slot in widget.slots) slot.id];
      _sizes = {for (final slot in widget.slots) slot.id: slot.size};
      _leaving.clear();
      _entering.clear();
      _collapsing.clear();
    }
    _syncSway();
  }

  @override
  void dispose() {
    _stopFollowingRoom();
    _makeWay?.cancel();
    _position?.removeListener(_follow);
    _scroller?.stopAutoScroll();
    _mouseDrag.dispose();
    _touchDrag.dispose();
    _heldOffset.dispose();
    _move.dispose();
    _sway.dispose();
    super.dispose();
  }

  void _syncSway() {
    if (!widget.editing || context.disableAnimations) {
      _sway.stop();
    } else if (!_sway.isAnimating) {
      _sway.repeat();
    }
  }

  void _reorder(VoidCallback change) {
    _stopFollowingRoom();
    setState(() {
      change();
      _moves++;
    });
    if (context.disableAnimations) {
      _move.value = 1;
    } else {
      _move.animateWith(
        SpringSimulation(_makeWaySpring, 0, 1, 0, snapToEnd: true),
      );
    }
  }

  void _save() {
    final shown = _shownSlots;
    if (listEquals(shown, widget.slots)) {
      return;
    }
    widget.onChanged(shown);
  }

  void _remove(String card) {
    setState(() => _leaving.add(card));
    _save();
  }

  void _resize(String card) {
    final spec = _specs[card];
    if (spec == null) {
      return;
    }
    final next = spec.nextSize(_sizeOf(card));
    _reorder(() => _sizes = {..._sizes, card: next});
    _save();
  }

  void _add(String card) {
    if (_collapsing.contains(card)) {
      return;
    }
    if (_leaving.remove(card)) {
      setState(() => _collapsing.add(card));
    } else {
      _reorder(() {
        _collapsing.add(card);
        _entering.add(card);
        _cards = [..._cards, card];
        _sizes = {
          ..._sizes,
          card: _specs[card]?.defaultSize ?? DashboardCardSize.medium,
        };
      });
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _scrollToRoomOf(card),
      );
    }
    _save();
  }

  // With animations off an animation's end arrives while it is being built.
  void _outsideBuild(VoidCallback run) {
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) => run());
    } else {
      run();
    }
  }

  void _collapsed(String card) => _outsideBuild(() {
    if (mounted && _collapsing.remove(card)) {
      setState(() {});
    }
  });

  void _settle(String card) => _outsideBuild(() {
    _entering.remove(card);
    if (mounted && _leaving.remove(card)) {
      _reorder(() => _cards = [..._cards]..remove(card));
    }
  });

  void _scrollToRoomOf(String card) {
    final box = _box;
    final place = box?.targetOf(card);
    final position = Scrollable.maybeOf(context)?.position;
    final viewport = box == null ? null : RenderAbstractViewport.maybeOf(box);
    if (box == null || place == null || position == null || viewport == null) {
      return;
    }
    final rect = widget.revealPadding.inflateRect(box.visual(place));
    final leading = viewport.getOffsetToReveal(box, 0, rect: rect).offset;
    final trailing = viewport.getOffsetToReveal(box, 1, rect: rect).offset;
    final from = position.pixels;
    final to = clampDouble(
      trailing > leading ? leading : clampDouble(from, trailing, leading),
      position.minScrollExtent,
      position.maxScrollExtent + box.targetHeight - box.size.height,
    );
    if ((to - from).abs() < precisionErrorTolerance) {
      return;
    }
    if (!_move.isAnimating) {
      position.jumpTo(to);
      return;
    }
    // Moved once each frame has laid the grown room out: a jump past the old
    // scroll end would send the position bouncing back to it.
    void follow() {
      final room = clampDouble(_move.value, 0, 1);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && position.hasPixels) {
          position.jumpTo(lerpDouble(from, to, room)!);
        }
      });
      if (!_move.isAnimating) {
        _stopFollowingRoom();
      }
    }

    _followRoom = follow;
    _move.addListener(follow);
  }

  void _stopFollowingRoom() {
    final follow = _followRoom;
    if (follow != null) {
      _move.removeListener(follow);
      _followRoom = null;
    }
  }

  double get _boxGap => widget.gap - DashboardEditBadge.overhang;

  void _press(String card, PointerDownEvent event) {
    if (_held != null || _leaving.contains(card)) {
      return;
    }
    _pressed = card;
    (_directDragKinds.contains(event.kind) ? _mouseDrag : _touchDrag)
        .addPointer(event);
  }

  Drag? _lift(Offset at) {
    final card = _pressed;
    final from = card == null ? null : _box?.shownOf(card);
    if (card == null || from == null || _held != null || !widget.editing) {
      return null;
    }
    final box = _box!;
    final scrollable = Scrollable.of(context);
    _position = scrollable.position..addListener(_follow);
    _scroller = EdgeDraggingAutoScroller(
      scrollable,
      velocityScalar: _autoScrollVelocity,
    );
    _grabbedPixels = scrollable.position.pixels;
    _grabbedAt = at;
    _pointer = at;
    _heldOffset.value = Offset.zero;
    _orderBefore = _cards;
    final target = box.targetOf(card);
    setState(() {
      _held = card;
      _raised = card;
      _heldFrom = from.topLeft & (target?.size ?? from.size);
    });
    return _HeldCard(
      onMoved: (at) {
        _pointer = at;
        _follow();
      },
      onLetGo: _letGo,
    );
  }

  /// How much of the held card and a place lie over each other, as a share
  /// of what the two cover together: a place of another size has to be aimed
  /// at, not merely passed over.
  double _coverOf(Rect hangs, Rect place) {
    final shared = hangs.intersect(place);
    if (shared.width <= 0 || shared.height <= 0) {
      return 0;
    }
    final area = shared.width * shared.height;
    return area /
        (hangs.width * hangs.height + place.width * place.height - area);
  }

  void _follow() {
    final held = _held;
    final position = _position;
    final box = _box;
    if (held == null || position == null || box == null) {
      return;
    }
    // A scroll corrected while the page lays out cannot rebuild it.
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _follow());
      return;
    }
    final offset =
        _pointer - _grabbedAt + Offset(0, position.pixels - _grabbedPixels);
    _heldOffset.value = offset;
    final hangs = _heldFrom.shift(box.fromStart(offset));
    ({Map<String, Rect> rects, double height}) layoutOf(List<String> order) =>
        dashboardFlowLayout(
          order,
          width: box.size.width,
          gap: _boxGap,
          columns: widget.columns,
          spanOf: _spanOf,
          heightOf: box.heightOf,
        );
    final others = [
      for (final card in _cards)
        if (card != held) card,
    ];
    // The order as it is goes first, so it stays unless another is better.
    var nearest = _cards;
    var nearestCover = _coverOf(hangs, layoutOf(_cards).rects[held]!);
    for (var index = 0; index <= others.length; index++) {
      final placed = [...others]..insert(index, held);
      // A card can sit beside an earlier one, so the order saved is the one
      // the rows read in.
      final order = dashboardFlowRows(
        placed,
        columns: widget.columns,
        spanOf: _spanOf,
      ).expand((row) => row).toList();
      final cover = _coverOf(hangs, layoutOf(order).rects[held]!);
      if (cover - nearestCover > precisionErrorTolerance) {
        nearest = order;
        nearestCover = cover;
      }
    }
    if (listEquals(nearest, _cards)) {
      _aimAt(null);
    } else if (!listEquals(nearest, _aimed)) {
      _aimAt(nearest);
    }
    _scroller?.startAutoScrollIfNecessary(
      box.localToGlobal(Offset(0, _heldFrom.top + offset.dy)) & _heldFrom.size,
    );
  }

  void _aimAt(List<String>? order) {
    _makeWay?.cancel();
    _aimed = order;
    _makeWay = order == null ? null : Timer(_makeWayDelay, _takeAim);
  }

  void _takeAim() {
    final aimed = _aimed;
    _aimAt(null);
    if (mounted && _held != null && aimed != null) {
      _reorder(() => _cards = aimed);
    }
  }

  void _release({required bool keep}) {
    _pressed = null;
    final aimed = _aimed;
    _aimAt(null);
    if (_held == null) {
      return;
    }
    if (aimed != null) {
      _cards = aimed;
    }
    _position?.removeListener(_follow);
    _position = null;
    _scroller?.stopAutoScroll();
    _scroller = null;
    _held = null;
    if (!keep) {
      _cards = _orderBefore;
    }
  }

  void _letGo({required bool keep}) {
    if (!mounted) {
      return;
    }
    _reorder(() => _release(keep: keep));
    if (keep) {
      _save();
    }
  }

  int _seedOf(String card) {
    final index = widget.specs.indexWhere((spec) => spec.id == card);
    return index < 0 ? card.hashCode % 31 : index;
  }

  Widget _editable(DashboardCardSpec spec) {
    final card = spec.id;
    final colorScheme = context.colorScheme;
    final l10n = context.l10n;
    final title = spec.title(context);
    final content = Stack(
      fit: StackFit.passthrough,
      children: [
        Padding(
          padding: DashboardEditBadge.room,
          child: Listener(
            onPointerDown: (event) => _press(card, event),
            child: AbsorbPointer(
              child: widget.cardBuilder(spec, _sizeOf(card), editing: true),
            ),
          ),
        ),
        if (spec.sizes.length > 1)
          PositionedDirectional(
            bottom: 0,
            end: DashboardEditBadge.overhang,
            child: DashboardEditBadge(
              glyph: AppGlyphs.customize,
              alignment: AlignmentDirectional.center,
              tooltip: l10n.dashResizeCard(title),
              onPressed: () => _resize(card),
            ),
          ),
        if (spec.removable)
          PositionedDirectional(
            top: 0,
            end: 0,
            child: DashboardEditBadge(
              glyph: AppGlyphs.remove,
              tooltip: l10n.dashRemoveCard(title),
              color: colorScheme.destructive,
              onPressed: () => _remove(card),
            ),
          ),
      ],
    );
    if (context.disableAnimations) {
      return content;
    }
    final sway = _spanOf(card) >= widget.columns && widget.columns > 1
        ? _wideCardSway
        : 1.0;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: card == _held ? 0 : sway),
      duration: _liftDuration,
      curve: Curves.easeOut,
      builder: (_, strength, child) => DashboardEditSway(
        sway: _sway,
        seed: _seedOf(card),
        strength: strength,
        child: child!,
      ),
      child: content,
    );
  }

  List<Widget> _addable(List<DashboardCardSpec> cards) {
    final twoColumns = widget.columns > 2;
    Widget row(DashboardCardSpec card) => _Collapse(
      key: ValueKey(card.id),
      collapsing: _collapsing.contains(card.id),
      vertical: !twoColumns,
      onCollapsed: () => _collapsed(card.id),
      child: ExcludeSemantics(
        excluding: _collapsing.contains(card.id),
        child: twoColumns
            ? DashboardEditRow(item: card, onAdd: () => _add(card.id))
            : Padding(
                padding: const EdgeInsets.only(bottom: DashboardEditRow.gap),
                child: DashboardEditRow(item: card, onAdd: () => _add(card.id)),
              ),
      ),
    );
    const below = EdgeInsets.only(bottom: DashboardEditRow.gap);
    return [
      const SizedBox(height: _addableTop),
      DashboardEditSectionLabel(context.l10n.dashAddableSection),
      IgnorePointer(
        ignoring: _collapsing.isNotEmpty,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (twoColumns)
              for (var index = 0; index < cards.length; index += 2)
                Padding(
                  padding: below,
                  child: Row(
                    spacing: widget.gap,
                    children: [
                      Expanded(child: row(cards[index])),
                      Expanded(
                        child: index + 1 < cards.length
                            ? row(cards[index + 1])
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                )
            else
              for (final card in cards) row(card),
          ],
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.editing;
    final density = DashboardDensityScope.of(context);
    final held = _held;
    final shown = _shown;
    final addable = [
      for (final spec in widget.specs)
        if (!shown.contains(spec.id) || _collapsing.contains(spec.id)) spec,
    ];
    final shape = AppShape.all(dashboardCardRadius(density));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (editing)
          BackLayerScope(onBack: widget.onDone, child: const SizedBox.shrink()),
        DashboardFlowLayout(
          key: _flow,
          columns: widget.columns,
          gap: _boxGap,
          moves: _moves,
          move: _move,
          held: held,
          heldFrom: _heldFrom,
          heldOffset: _heldOffset,
          raised: _raised,
          children: [
            for (final card in _cards)
              if (_specs[card] case final spec?)
                DashboardFlowChild(
                  key: ValueKey(card),
                  card: card,
                  span: _spanOf(card),
                  // The sway and the held card repaint every frame; the
                  // boundary keeps that to this card.
                  child: editing
                      ? RepaintBoundary(
                          child: _Presence(
                            held: card == held,
                            entering: _entering.contains(card),
                            leaving: _leaving.contains(card),
                            shape: shape,
                            onSettled: () => _settle(card),
                            child: _editable(spec),
                          ),
                        )
                      : Padding(
                          padding: DashboardEditBadge.room,
                          child: widget.cardBuilder(
                            spec,
                            _sizeOf(card),
                            editing: false,
                          ),
                        ),
                ),
          ],
        ),
        if (editing && addable.isNotEmpty)
          Padding(
            padding: const EdgeInsetsDirectional.only(
              end: DashboardEditBadge.overhang,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: _addable(addable),
            ),
          ),
      ],
    );
  }
}

/// The row of a card just added closes in place and its slot takes no tap
/// until it has, so the row below that moves up under the finger is not
/// pressed by a second tap meant for the one that went.
class _Collapse extends StatelessWidget {
  const _Collapse({
    super.key,
    required this.collapsing,
    required this.vertical,
    required this.onCollapsed,
    required this.child,
  });

  final bool collapsing;
  final bool vertical;
  final VoidCallback onCollapsed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: collapsing ? 0 : 1),
      duration: context.motionDuration(_collapseDuration),
      curve: Curves.easeOutCubic,
      onEnd: collapsing ? onCollapsed : null,
      builder: (_, open, child) => vertical
          ? ClipRect(
              clipBehavior: open == 1 ? Clip.none : Clip.hardEdge,
              child: Align(
                alignment: Alignment.topCenter,
                heightFactor: open,
                child: child,
              ),
            )
          : Transform.scale(scale: open, child: child),
      child: child,
    );
  }
}

class _HeldCard extends Drag {
  _HeldCard({required this.onMoved, required this.onLetGo});

  final ValueChanged<Offset> onMoved;
  final void Function({required bool keep}) onLetGo;

  @override
  void update(DragUpdateDetails details) => onMoved(details.globalPosition);

  @override
  void end(DragEndDetails details) => onLetGo(keep: true);

  @override
  void cancel() => onLetGo(keep: false);
}

class _Presence extends StatelessWidget {
  const _Presence({
    required this.held,
    required this.entering,
    required this.leaving,
    required this.shape,
    required this.onSettled,
    required this.child,
  });

  final bool held;
  final bool entering;
  final bool leaving;
  final ShapeBorder? shape;
  final VoidCallback onSettled;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final waitsForRoom = entering && !leaving;
    final whole = waitsForRoom
        ? _roomWait + _presenceDuration
        : _presenceDuration;
    return IgnorePointer(
      ignoring: leaving,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: entering ? 0 : 1, end: leaving ? 0 : 1),
        duration: context.motionDuration(whole),
        curve: waitsForRoom
            ? Interval(
                _roomWait.inMicroseconds / whole.inMicroseconds,
                1,
                curve: Curves.easeOutCubic,
              )
            : Curves.easeOutCubic,
        onEnd: onSettled,
        builder: (_, presence, child) => Opacity(
          opacity: presence,
          child: Transform.scale(
            scale: lerpDouble(_appearScale, 1, presence),
            child: child,
          ),
        ),
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: held ? 1 : 0),
          duration: context.motionDuration(_liftDuration),
          curve: Curves.easeOut,
          builder: (_, lift, child) =>
              DashboardEditLift(lift: lift, shape: shape, child: child!),
          child: child,
        ),
      ),
    );
  }
}
