import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/navigation.dart';
import '../../flclash/dashboard/dashboard.dart';
import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../models/node.dart';
import '../../native/widget_summary.dart';
import '../../state/instances.dart';
import '../../state/nodes.dart';
import '../../state/providers.dart';
import '../../util/format.dart';
import '../../widgets/stale_banner.dart';
import '../../widgets/status.dart';
import '../node_detail/node_detail_page.dart';
import 'node_list_model.dart';
import 'node_widgets.dart';

/// The panel's nodes, searched, filtered and sorted, as a list or a grid.
///
/// The overview opens it on a [group], a [region] (a flag) or a [status];
/// each shows as a chip under the bar that clears it.
class NodesPage extends ConsumerStatefulWidget {
  const NodesPage({super.key, this.group, this.region, this.status});

  final String? group;
  final String? region;
  final NodeStatusFilter? status;

  @override
  ConsumerState<NodesPage> createState() => _NodesPageState();
}

class _NodesPageState extends ConsumerState<NodesPage> {
  final _keywords = ValueNotifier<List<ScaffoldKeyword>>(const []);
  String _search = '';
  String? _group;
  String? _region;
  NodeStatusFilter? _status;
  late NodeSort _sort;
  late bool _onlineFirst;
  late NodeLayout _layout;
  late NodeDensity _density;
  late NodeCardSize _size;
  late NodeIconStyle _icon;
  late bool _hideOffline;

  /// Opened from the overview on a filter of its own: the list's saved
  /// group and "hide offline" would contradict it (no offline nodes on the
  /// Offline card's list), and a group picked here is not kept.
  late bool _groupGiven;
  late final String? _instanceId = ref.read(instancesProvider).selectedId;

  @override
  void initState() {
    super.initState();
    final prefs = ref.read(prefsProvider);
    _groupGiven = widget.group != null || widget.region != null || widget.status != null;
    _group = widget.group ?? (_groupGiven ? null : NodeListPrefs.group(prefs, _instanceId));
    _region = widget.region;
    _status = widget.status;
    _sort = NodeListPrefs.sort(prefs);
    _onlineFirst = NodeListPrefs.onlineFirst(prefs);
    _layout = NodeListPrefs.layout(prefs);
    _density = NodeListPrefs.density(prefs);
    _size = NodeListPrefs.size(prefs);
    _icon = NodeListPrefs.icon(prefs);
    _hideOffline = !_groupGiven && NodeListPrefs.hideOffline(prefs);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncKeywords();
  }

  @override
  void dispose() {
    _keywords.dispose();
    super.dispose();
  }

  String _groupLabel(String group) => group == NodeFilters.ungrouped ? context.l10n.nodesUngrouped : group;

  String _statusLabel(NodeStatusFilter status) {
    final l10n = context.l10n;
    return switch (status) {
      NodeStatusFilter.online => l10n.online,
      NodeStatusFilter.offline => l10n.offline,
      NodeStatusFilter.expiring => l10n.nodesExpiringFilter,
      NodeStatusFilter.trafficAlert => l10n.nodesTrafficAlertFilter,
    };
  }

  void _syncKeywords() {
    final l10n = context.l10n;
    final region = _region;
    final status = _status;
    // The group shows as the selected chip over the list, not as a keyword.
    _keywords.value = [
      if (region != null)
        ScaffoldKeyword(
          key: 'region',
          label: l10n.nodesRegionFilter(region),
          onDeleted: () => _update(() => _region = null),
        ),
      if (status != null)
        ScaffoldKeyword(key: 'status', label: _statusLabel(status), onDeleted: () => _update(() => _status = null)),
    ];
  }

  void _update(VoidCallback change) {
    setState(change);
    _syncKeywords();
  }

  void _setGroup(String? group) {
    _update(() => _group = group);
    if (!_groupGiven) NodeListPrefs.setGroup(ref.read(prefsProvider), _instanceId, group);
  }

  void _setSort(NodeSort sort) {
    setState(() => _sort = sort);
    NodeListPrefs.setSort(ref.read(prefsProvider), sort);
  }

  void _setOnlineFirst(bool value) {
    setState(() => _onlineFirst = value);
    NodeListPrefs.setOnlineFirst(ref.read(prefsProvider), value);
  }

  void _setLayout(NodeLayout layout) {
    setState(() => _layout = layout);
    NodeListPrefs.setLayout(ref.read(prefsProvider), layout);
  }

  String _layoutLabel(NodeLayout layout) {
    final l10n = context.l10n;
    return switch (layout) {
      NodeLayout.list => l10n.nodesLayoutCards,
      NodeLayout.grid => l10n.nodesGridView,
      NodeLayout.compact => l10n.nodesLayoutCompact,
    };
  }

  String _sortLabel(NodeSort sort) {
    final l10n = context.l10n;
    return switch (sort) {
      NodeSort.weight => l10n.nodesSortDefault,
      NodeSort.name => l10n.nodesSortName,
      NodeSort.cpu => l10n.nodesSortCpu,
      NodeSort.memory => l10n.nodesSortMemory,
      NodeSort.network => l10n.nodesSortNetwork,
      NodeSort.traffic => l10n.nodesSortTraffic,
      NodeSort.expiry => l10n.nodesSortExpiry,
    };
  }

  /// One option of the menu as a submenu of choices, as FlClash's.
  PopupMenuItem _options<T>({
    required Glyph glyph,
    required String label,
    required List<T> options,
    required T value,
    required String Function(T option) textOf,
    required ValueSetter<T> onSelected,
    PopupMenuSection? section,
  }) => PopupMenuItem(
    glyph: glyph,
    label: label,
    detail: textOf(value),
    section: section,
    subItems: [
      for (final option in options)
        PopupMenuItem(label: textOf(option), checked: option == value, onPressed: () => onSelected(option)),
    ],
  );

  String _densityLabel(NodeDensity density) {
    final l10n = context.l10n;
    return switch (density) {
      NodeDensity.loose => l10n.nodesLoose,
      NodeDensity.standard => l10n.nodesStandard,
      NodeDensity.tight => l10n.nodesTight,
    };
  }

  String _sizeLabel(NodeCardSize size) {
    final l10n = context.l10n;
    return switch (size) {
      NodeCardSize.loose => l10n.nodesLoose,
      NodeCardSize.standard => l10n.nodesStandard,
      NodeCardSize.compact => l10n.nodesTight,
    };
  }

  String _iconLabel(NodeIconStyle icon) {
    final l10n = context.l10n;
    return switch (icon) {
      NodeIconStyle.flag => l10n.nodesIconFlag,
      NodeIconStyle.code => l10n.nodesIconCode,
      NodeIconStyle.hidden => l10n.nodesIconHidden,
    };
  }

  /// 风格, 排序, 布局, 尺寸 and 图标样式, as FlClash's proxies page offers
  /// them, then what to show. Seven rows, all in view: a prism menu shows
  /// seven and scrolls to the first ticked one. (The list refreshes itself
  /// every two seconds.)
  List<PopupMenuItem> _menu(NodesState state) {
    final l10n = context.l10n;
    final prefs = ref.read(prefsProvider);
    return [
      _options(
        glyph: AppGlyphs.appsList,
        label: l10n.nodesStyle,
        section: const PopupMenuSection(),
        options: NodeLayout.values,
        value: _layout,
        textOf: _layoutLabel,
        onSelected: _setLayout,
      ),
      _options(
        glyph: AppGlyphs.sort,
        label: l10n.sort,
        options: NodeSort.values,
        value: _sort,
        textOf: _sortLabel,
        onSelected: _setSort,
      ),
      _options(
        glyph: AppGlyphs.dashboard,
        label: l10n.nodesDensity,
        options: NodeDensity.values,
        value: _density,
        textOf: _densityLabel,
        onSelected: (v) {
          setState(() => _density = v);
          NodeListPrefs.setDensity(prefs, v);
        },
      ),
      _options(
        glyph: AppGlyphs.textSize,
        label: l10n.nodesSize,
        options: NodeCardSize.values,
        value: _size,
        textOf: _sizeLabel,
        onSelected: (v) {
          setState(() => _size = v);
          NodeListPrefs.setSize(prefs, v);
        },
      ),
      _options(
        glyph: AppGlyphs.iconTile,
        label: l10n.nodesIconStyle,
        options: NodeIconStyle.values,
        value: _icon,
        textOf: _iconLabel,
        onSelected: (v) {
          setState(() => _icon = v);
          NodeListPrefs.setIcon(prefs, v);
        },
      ),
      PopupMenuItem(
        label: l10n.nodesOnlineFirst,
        glyph: AppGlyphs.status,
        checked: _onlineFirst,
        keepsOpen: true,
        section: const PopupMenuSection(),
        onPressed: () => _setOnlineFirst(!_onlineFirst),
      ),
      PopupMenuItem(
        label: l10n.nodesHideOffline,
        glyph: AppGlyphs.eyeOff,
        checked: _hideOffline,
        keepsOpen: true,
        onPressed: () {
          setState(() => _hideOffline = !_hideOffline);
          NodeListPrefs.setHideOffline(prefs, _hideOffline);
        },
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = ref.watch(nodesProvider);
    listenWidgetSummary(ref);
    // A kept group the panel no longer has (renamed, emptied) filters as none.
    var group = _group;
    if (group != null && state.nodes.isNotEmpty) {
      final exists = group == NodeFilters.ungrouped
          ? state.nodes.any((n) => n.group.isEmpty)
          : state.groups.contains(group);
      if (!exists) group = null;
    }
    final filtered = group != null || _region != null || _status != null || _hideOffline;
    final query = NodeQuery(
      search: _search,
      group: group,
      region: _region,
      status: _status,
      sort: _sort,
      onlineFirst: _onlineFirst,
      hideOffline: _hideOffline,
    );
    final nodes = query.apply(state);
    final Widget body;
    if (state.nodes.isEmpty && state.loading) {
      body = const LoadingView();
    } else if (state.nodes.isEmpty && state.error != null) {
      body = ErrorView(error: state.error!, onRetry: () => ref.read(nodesProvider.notifier).refresh(forceNodes: true));
    } else if (state.nodes.isEmpty) {
      body = EmptyView(label: l10n.nodesEmpty);
    } else if (nodes.isEmpty) {
      body = EmptyView(
        label: l10n.nodesNoMatch,
        action: filtered
            ? FilledButton(
                onPressed: () => _update(() {
                  _group = null;
                  _region = null;
                  _status = null;
                  _hideOffline = false;
                }),
                child: Text(l10n.nodesClearFilters),
              )
            : null,
      );
    } else {
      body = _NodeCollection(
        nodes: nodes,
        state: state,
        layout: _layout,
        density: _density,
        size: _size,
        icon: _icon,
        group: group,
        groupLabel: _groupLabel,
        onGroup: _setGroup,
      );
    }
    return Scaffold(
      title: l10n.navNodes,
      searchState: AppBarSearchState(onSearch: (value) => setState(() => _search = value)),
      keywords: _keywords,
      menuItems: _menu(state),
      body: body,
    );
  }
}

/// The nodes in the chosen style (cards, a grid of smaller cards, or rows),
/// under the summary and a row of group chips. The layout sets how many to a
/// row and how far apart, the size what each card shows, as FlClash's
/// proxies page.
class _NodeCollection extends StatelessWidget {
  const _NodeCollection({
    required this.nodes,
    required this.state,
    required this.layout,
    required this.density,
    required this.size,
    required this.icon,
    required this.group,
    required this.groupLabel,
    required this.onGroup,
  });

  final List<Node> nodes;
  final NodesState state;
  final NodeLayout layout;
  final NodeDensity density;
  final NodeCardSize size;
  final NodeIconStyle icon;
  final String? group;
  final String Function(String group) groupLabel;
  final ValueChanged<String?> onGroup;

  /// Below this a grid card trades its rings for bars.
  static const _ringCardWidth = 170.0;

  @override
  Widget build(BuildContext context) {
    final groups = [...state.groups, if (state.nodes.any((node) => node.group.isEmpty)) NodeFilters.ungrouped];
    // A lone "ungrouped" chip filters nothing, so chips need a real group.
    final showGroups = state.groups.isNotEmpty;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final side = dashboardSideOf(width);
        final narrowView = width < 640;
        final gap = switch (density) {
          NodeDensity.loose => narrowView ? 16.0 : 20.0,
          NodeDensity.standard => narrowView ? 10.0 : 14.0,
          NodeDensity.tight => narrowView ? 6.0 : 8.0,
        };
        final inner = width - side * 2;
        final base = switch (layout) {
          NodeLayout.grid => (inner / 280).floor().clamp(2, 6),
          NodeLayout.compact => inner >= 900 ? 2 : 1,
          NodeLayout.list => inner >= 1100 ? 2 : 1,
        };
        // One more to a row when tight, one fewer when loose (FlClash's
        // getProxiesColumns), as long as each card keeps room for itself.
        final minWidth = switch (layout) {
          NodeLayout.grid => 96.0,
          NodeLayout.compact => 260.0,
          NodeLayout.list => 280.0,
        };
        var columns = switch (density) {
          NodeDensity.loose => base - 1,
          NodeDensity.standard => base,
          NodeDensity.tight => base + 1,
        }.clamp(1, 8);
        double cellOf(int n) => (inner - gap * (n - 1)) / n;
        while (columns > 1 && cellOf(columns) < minWidth) {
          columns--;
        }
        final cell = cellOf(columns);
        final rowGap = layout == NodeLayout.compact ? (gap * 0.6).roundToDouble() : gap;
        final rows = (nodes.length / columns).ceil();
        final wide = layout == NodeLayout.list && cell >= 600;
        final narrow = layout == NodeLayout.grid && cell < _ringCardWidth;
        final header = showGroups ? 2 : 1;
        return NodeCardStyle(
          size: size,
          icon: icon,
          child: CustomScrollView(
            controller: sheetScrollController(context),
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(side, context.contentTopPadding, side, 16 + context.bottomInset),
                sliver: SliverList.separated(
                  itemCount: rows + header,
                  separatorBuilder: (context, index) => SizedBox(height: index < header ? gap : rowGap),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const StaleBanner(padding: EdgeInsets.only(bottom: 8)),
                          _Summary(nodes: nodes, state: state),
                        ],
                      );
                    }
                    if (index == 1 && showGroups) {
                      return _GroupChips(groups: groups, selected: group, label: groupLabel, onSelected: onGroup);
                    }
                    final row = index - header;
                    final start = row * columns;
                    final cards = Row(
                      crossAxisAlignment: columns > 1 ? CrossAxisAlignment.stretch : CrossAxisAlignment.start,
                      spacing: gap,
                      children: [
                        for (var i = start; i < start + columns; i++)
                          Expanded(
                            child: i < nodes.length ? _card(context, nodes[i], wide, narrow) : const SizedBox.shrink(),
                          ),
                      ],
                    );
                    // Cards side by side take the tallest one's height, as a
                    // footer that wraps to a second line would leave them
                    // ragged.
                    return columns > 1 ? IntrinsicHeight(child: cards) : cards;
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _card(BuildContext context, Node node, bool wide, bool narrow) {
    final status = state.statusOf(node.uuid);
    void open() => pushPage(context, NodeDetailPage(uuid: node.uuid));
    return switch (layout) {
      NodeLayout.grid => NodeGridCard(node: node, status: status, narrow: narrow, onTap: open),
      NodeLayout.compact => NodeCompactRow(node: node, status: status, onTap: open),
      NodeLayout.list => NodeCard(node: node, status: status, wide: wide, onTap: open),
    };
  }
}

/// "All" and each group, as the Komari page lists them; one tap filters.
class _GroupChips extends StatelessWidget {
  const _GroupChips({required this.groups, required this.selected, required this.label, required this.onSelected});

  final List<String> groups;
  final String? selected;
  final String Function(String group) label;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    final side = dashboardSideOf(MediaQuery.sizeOf(context).width);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      // Scroll out to the screen's edges rather than clip at the padding.
      clipBehavior: Clip.none,
      child: Row(
        spacing: 8,
        children: [
          Chip(label: context.l10n.nodesAllGroups, selected: selected == null, onPressed: () => onSelected(null)),
          for (final group in groups)
            Chip(
              label: label(group),
              selected: group == selected,
              onPressed: () => onSelected(group == selected ? null : group),
            ),
          SizedBox(width: side - 8),
        ],
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.nodes, required this.state});

  final List<Node> nodes;
  final NodesState state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final online = nodes.where((node) => state.isOnline(node.uuid)).length;
    final offline = nodes.length - online;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        spacing: 8,
        children: [
          Expanded(
            child: Text(
              l10n.nodesCount(nodes.length),
              style: AppTextStyle.subheadline
                  .of(context, emphasized: true)
                  .copyWith(color: context.colorScheme.onSurfaceVariant),
            ),
          ),
          DashboardChip(label: [online, l10n.online].join(' '), tone: DashboardChipTone.ok, dot: true),
          if (offline > 0)
            DashboardChip(label: [offline, l10n.offline].join(' '), tone: DashboardChipTone.error, dot: true),
        ],
      ),
    );
  }
}

String _systemLine(Node node) => [
  ?node.os,
  ?node.arch,
  if (node.cpuCores case final cores?) '$cores C',
].where((part) => part.isNotEmpty).join(' · ');

/// The name of a node, its region and whether it is online; the compact
/// size leaves out the system line.
class _NodeTitle extends StatelessWidget {
  const _NodeTitle({required this.node, required this.status});

  final Node node;
  final NodeStatus? status;

  @override
  Widget build(BuildContext context) {
    final compact = NodeCardStyle.sizeOf(context) == NodeCardSize.compact;
    final online = status?.online ?? false;
    final name = Row(
      spacing: 6,
      children: [
        OnlineDot(online: online),
        Flexible(
          child: Text(
            node.displayName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: compact ? AppTextStyle.subheadline.of(context, emphasized: true) : AppTextStyle.headline.of(context),
          ),
        ),
      ],
    );
    final system = _systemLine(node);
    return Row(
      spacing: 10,
      children: [
        ...regionIcons(context, node.region, size: compact ? 20 : 24),
        Expanded(
          child: compact
              ? name
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  spacing: 2,
                  children: [
                    name,
                    Text(
                      online || status == null
                          ? (system.isEmpty ? ' ' : system)
                          : [context.l10n.offline, shortTime(status?.time ?? node.lastSeenAt)].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DashboardText.label(context),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

double _spacingOf(NodeCardSize size) => switch (size) {
  NodeCardSize.compact => 8,
  NodeCardSize.standard => 12,
  NodeCardSize.loose => 14,
};

/// A node as a full-width card: its title, its usage and its traffic, with
/// the usage beside the title when [wide]. Compact keeps the title and the
/// usage; loose adds load, processes and connections.
class NodeCard extends StatelessWidget {
  const NodeCard({super.key, required this.node, required this.status, this.wide = false, this.onTap});

  final Node node;
  final NodeStatus? status;
  final bool wide;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final size = NodeCardStyle.sizeOf(context);
    final status = this.status;
    final online = status?.online ?? false;
    final tags = NodeTag.of(node);
    final spacing = _spacingOf(size);
    final usage = [
      UsageRow(
        label: l10n.nodesCpu,
        value: online ? status!.cpuFraction : 0,
        detail: online ? Format.percent(status!.cpu) : '–',
        stacked: true,
      ),
      UsageRow(
        label: l10n.nodesMemory,
        value: online ? status!.ramFraction : 0,
        detail: online ? Format.ratio(status!.ramFraction) : '–',
        stacked: true,
      ),
      UsageRow(
        label: l10n.nodesDisk,
        value: online ? status!.diskFraction : 0,
        detail: online ? Format.ratio(status!.diskFraction) : '–',
        stacked: true,
      ),
    ];
    final title = _NodeTitle(node: node, status: status);
    final top = wide
        ? Row(
            spacing: 16,
            children: [
              Expanded(flex: 4, child: title),
              for (final row in usage) Expanded(flex: 2, child: row),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            spacing: spacing,
            children: [
              title,
              Row(spacing: 12, children: [for (final row in usage) Expanded(child: row)]),
            ],
          );
    return DashboardCard(
      onTap: onTap,
      semanticLabel: node.displayName,
      padding: switch (size) {
        NodeCardSize.compact => const EdgeInsets.fromLTRB(14, 10, 14, 10),
        NodeCardSize.standard => const EdgeInsets.fromLTRB(16, 14, 16, 14),
        NodeCardSize.loose => const EdgeInsets.fromLTRB(18, 16, 18, 16),
      },
      child: Opacity(
        opacity: online || status == null ? 1 : 0.72,
        // Stretched to a taller neighbour's height, the footer keeps to
        // the bottom.
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          mainAxisSize: MainAxisSize.min,
          spacing: spacing,
          children: [
            top,
            if (size != NodeCardSize.compact)
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                spacing: spacing,
                children: [
                  if (size == NodeCardSize.loose) NodeDetailsLine(status: status),
                  Row(
                    spacing: 10,
                    children: [
                      Expanded(
                        child: NodeFooter(node: node, status: status),
                      ),
                      if (tags.isNotEmpty)
                        Flexible(
                          child: Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: NodeTagLine(tags: tags),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// A node as a card in a grid, its usage as three rings (bars when the
/// card is [narrow]). Compact keeps the title and the usage; loose has
/// larger rings and adds load, processes and connections.
class NodeGridCard extends StatelessWidget {
  const NodeGridCard({super.key, required this.node, required this.status, this.narrow = false, this.onTap});

  final Node node;
  final NodeStatus? status;

  /// Too narrow for three rings side by side.
  final bool narrow;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final size = NodeCardStyle.sizeOf(context);
    final status = this.status;
    final online = status?.online ?? false;
    final tags = NodeTag.of(node);
    final spacing = _spacingOf(size);
    double of(double Function(NodeStatus status) read) => online ? read(status!) : 0;
    final usage = [
      (l10n.nodesCpu, of((s) => s.cpuFraction), Format.percent(status?.cpu)),
      (l10n.nodesMemory, of((s) => s.ramFraction), Format.ratio(status?.ramFraction)),
      (l10n.nodesDisk, of((s) => s.diskFraction), Format.ratio(status?.diskFraction)),
    ];
    final ring = switch (size) {
      NodeCardSize.compact => 42.0,
      NodeCardSize.standard => 52.0,
      NodeCardSize.loose => 60.0,
    };
    return DashboardCard(
      onTap: onTap,
      semanticLabel: node.displayName,
      padding: EdgeInsets.all(switch (size) {
        NodeCardSize.compact => 12,
        NodeCardSize.standard => 14,
        NodeCardSize.loose => 16,
      }),
      child: Opacity(
        opacity: online || status == null ? 1 : 0.72,
        // Stretched to a taller neighbour's height, the footer keeps to
        // the bottom.
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          mainAxisSize: MainAxisSize.min,
          spacing: spacing,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              spacing: spacing,
              children: [
                _NodeTitle(node: node, status: status),
                if (narrow)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    spacing: 6,
                    children: [
                      for (final (label, value, text) in usage)
                        UsageRow(label: label, value: value, detail: online ? text : '–', stacked: true),
                    ],
                  )
                else
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      for (final (label, value, _) in usage)
                        Flexible(
                          child: UsageRing(value: value, label: label, size: ring),
                        ),
                    ],
                  ),
              ],
            ),
            if (size != NodeCardSize.compact)
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                spacing: spacing,
                children: [
                  if (size == NodeCardSize.loose) NodeDetailsLine(status: status),
                  NodeFooter(node: node, status: status),
                  NodeTagLine(tags: tags),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
