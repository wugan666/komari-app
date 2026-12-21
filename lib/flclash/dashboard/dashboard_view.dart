// Adapted from FlClash lib/views/dashboard/dashboard.dart (GPL-3.0)
//
// FlClash's page switches between a phone list, a two column flow and a fixed
// desktop grid of its own cards. This one is a generic page: it takes the
// cards a page registers and lays them out in the flow at every width, two
// grid units a row on a phone and four on a tablet. The layout is kept in the
// preferences under `dashboard.layout.<scope>`.
import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../state/providers.dart';
import '../ui/ui.dart';
import 'edit.dart';
import 'flow.dart';
import 'layout.dart';
import 'registry.dart';
import 'style.dart';

class DashboardView extends ConsumerStatefulWidget {
  const DashboardView({
    super.key,
    required this.scope,
    required this.cards,
    required this.defaults,
    required this.title,
    this.titleMenuItems = const [],
    this.iconActions = const [],
    this.menuItems = const [],
    this.header,
    this.footer,
    this.placeholder,
    this.isLoading = false,
  });

  /// Names the saved layout, so pages keep layouts of their own.
  final String scope;

  /// Every card the page offers, in the order the editor lists them.
  final List<DashboardCardSpec> cards;

  /// The layout before the user changes it, and after a reset.
  final List<DashboardSlot> defaults;
  final String title;
  final List<PopupMenuItem> titleMenuItems;
  final List<IconButtonData> iconActions;
  final List<PopupMenuItem> menuItems;

  /// Above the cards, scrolling with them.
  final Widget? header;
  final Widget? footer;

  /// Shown in place of the cards, while there is nothing to show in them.
  final Widget? placeholder;
  final bool isLoading;

  @override
  ConsumerState<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends ConsumerState<DashboardView> {
  var _editing = false;
  late var _specs = _specsOf(widget.cards);
  late var _slots = _load();
  final _cardKeys = <String, GlobalKey>{};
  late final ScrollController _controller;

  static Map<String, DashboardCardSpec> _specsOf(
    List<DashboardCardSpec> cards,
  ) => {for (final card in cards) card.id: card};

  List<DashboardSlot> get _defaults => [
    for (final slot in widget.defaults)
      if (_specs[slot.id] case final spec?)
        DashboardSlot(slot.id, spec.fit(slot.size)),
  ];

  List<DashboardSlot> _load() =>
      DashboardLayoutStore.load(
        ref.read(prefsProvider),
        widget.scope,
        _specs,
      ) ??
      _defaults;

  @override
  void initState() {
    super.initState();
    _controller = sheetScrollController(context);
  }

  @override
  void didUpdateWidget(DashboardView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.cards, widget.cards)) {
      _specs = _specsOf(widget.cards);
    }
    if (oldWidget.scope != widget.scope) {
      _slots = _load();
      _editing = false;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _edit(bool editing) {
    if (_editing != editing) {
      setState(() => _editing = editing);
    }
  }

  void _changed(List<DashboardSlot> slots) {
    setState(() => _slots = slots);
    DashboardLayoutStore.save(ref.read(prefsProvider), widget.scope, slots);
  }

  void _reset() {
    DashboardLayoutStore.clear(ref.read(prefsProvider), widget.scope);
    setState(() => _slots = _defaults);
  }

  GlobalKey _cardKeyOf(String card) =>
      _cardKeys.putIfAbsent(card, GlobalKey.new);

  Widget _card(
    DashboardCardSpec spec,
    DashboardCardSize size, {
    required bool editing,
  }) {
    final card = RepaintBoundary(
      key: _cardKeyOf(spec.id),
      child: Builder(builder: (context) => spec.builder(context, size)),
    );
    return editing ? card : _OnScreen(child: card);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final placeholder = widget.placeholder;
    final editing = _editing && placeholder == null;
    return Scaffold(
      backgroundColor: DashboardColors.of(context).page,
      title: widget.title,
      titleMenuItems: editing ? const [] : widget.titleMenuItems,
      isLoading: widget.isLoading,
      confirmationAction: editing
          ? IconButtonData(
              glyph: AppGlyphs.check,
              tooltip: l10n.dashDone,
              onPressed: () => _edit(false),
            )
          : null,
      iconActions: editing
          ? const []
          : [
              ...widget.iconActions,
              if (placeholder == null)
                IconButtonData(
                  glyph: AppGlyphs.edit,
                  tooltip: l10n.dashEditCards,
                  onPressed: () => _edit(true),
                ),
            ],
      menuItems: editing
          ? [
              PopupMenuItem(
                label: l10n.dashResetLayout,
                glyph: AppGlyphs.reset,
                onPressed: _reset,
              ),
            ]
          : widget.menuItems,
      body: placeholder ?? LayoutBuilder(builder: _buildCards),
    );
  }

  Widget _buildCards(BuildContext context, BoxConstraints constraints) {
    final scale = math.max(1.0, MediaQuery.textScalerOf(context).scale(1));
    final room = constraints.biggest / scale;
    final density = DashboardDensity.of(room);
    final columns = dashboardColumnsOf(room.width);
    final side = dashboardSideOf(constraints.maxWidth);
    final gap = density.isDesktop ? 16.0 : 12.0;
    final top = context.contentTopPadding;
    final bottom = 16 + context.bottomInset;
    const badgeRoom = DashboardEditBadge.room;
    final header = widget.header;
    final footer = widget.footer;
    return DashboardDensityScope(
      density: density,
      scale: scale,
      child: CustomScrollView(
        controller: _controller,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: EdgeInsetsDirectional.fromSTEB(
              side,
              top,
              side,
              bottom,
            ).subtract(badgeRoom),
            // A lazy list estimates the cards it has not laid out from the
            // ones it has; cards this uneven move the scroll end as it goes.
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (header != null)
                    Padding(
                      padding: badgeRoom.add(
                        EdgeInsets.only(bottom: gap - badgeRoom.top),
                      ),
                      child: header,
                    ),
                  DashboardFlow(
                    slots: _slots,
                    specs: widget.cards,
                    columns: columns,
                    gap: gap,
                    editing: _editing,
                    revealPadding: EdgeInsets.only(top: top, bottom: bottom),
                    cardBuilder: _card,
                    onChanged: _changed,
                    onDone: () => _edit(false),
                  ),
                  if (footer != null)
                    Padding(
                      padding: badgeRoom.add(
                        EdgeInsets.only(top: gap - badgeRoom.top),
                      ),
                      child: footer,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Stops a card's tickers out of view, where an update still costs a frame of
/// the whole screen.
class _OnScreen extends StatefulWidget {
  const _OnScreen({required this.child});

  final Widget child;

  @override
  State<_OnScreen> createState() => _OnScreenState();
}

class _OnScreenState extends State<_OnScreen> {
  ScrollPosition? _position;
  var _shown = true;
  var _checkPending = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final position = Scrollable.maybeOf(context)?.position;
    if (position != _position) {
      _position?.removeListener(_checkAfterLayout);
      _position = position?..addListener(_checkAfterLayout);
    }
  }

  @override
  void dispose() {
    _position?.removeListener(_checkAfterLayout);
    super.dispose();
  }

  // Only layout places the card, and a card above can move it unscrolled.
  void _checkAfterLayout() {
    if (_checkPending) {
      return;
    }
    _checkPending = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _checkPending = false;
      _check();
    });
  }

  void _check() {
    final box = mounted ? context.findRenderObject() : null;
    if (box is! RenderBox || !box.hasSize || !box.attached) {
      return;
    }
    final RenderObject? viewport = RenderAbstractViewport.maybeOf(box);
    if (viewport is! RenderBox) {
      return;
    }
    final rect = MatrixUtils.transformRect(
      box.getTransformTo(viewport),
      Offset.zero & box.size,
    );
    final shown = rect.overlaps(Offset.zero & viewport.size);
    if (shown != _shown) {
      setState(() => _shown = shown);
    }
  }

  @override
  Widget build(BuildContext context) {
    _checkAfterLayout();
    return TickerMode(enabled: _shown, child: widget.child);
  }
}
