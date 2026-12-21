import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/navigation.dart';
import '../../flclash/dashboard/dashboard.dart';
import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../models/node.dart';
import '../../state/nodes.dart';
import '../../state/providers.dart';
import '../../util/format.dart';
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

  /// Whether the group came from the overview, and so is not kept.
  late bool _groupGiven;

  @override
  void initState() {
    super.initState();
    final prefs = ref.read(prefsProvider);
    _groupGiven = widget.group != null;
    _group = widget.group ?? NodeListPrefs.group(prefs);
    _region = widget.region;
    _status = widget.status;
    _sort = NodeListPrefs.sort(prefs);
    _onlineFirst = NodeListPrefs.onlineFirst(prefs);
    _layout = NodeListPrefs.layout(prefs);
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

  String _groupLabel(String group) =>
      group == NodeFilters.ungrouped ? context.l10n.nodesUngrouped : group;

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
    final group = _group;
    final region = _region;
    final status = _status;
    _keywords.value = [
      if (group != null)
        ScaffoldKeyword(
          key: 'group',
          label: l10n.nodesGroupFilter(_groupLabel(group)),
          onDeleted: () => _setGroup(null),
        ),
      if (region != null)
        ScaffoldKeyword(
          key: 'region',
          label: l10n.nodesRegionFilter(region),
          onDeleted: () => _update(() => _region = null),
        ),
      if (status != null)
        ScaffoldKeyword(
          key: 'status',
          label: _statusLabel(status),
          onDeleted: () => _update(() => _status = null),
        ),
    ];
  }

  void _update(VoidCallback change) {
    setState(change);
    _syncKeywords();
  }

  void _setGroup(String? group) {
    _update(() => _group = group);
    if (!_groupGiven) NodeListPrefs.setGroup(ref.read(prefsProvider), group);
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

  List<PopupMenuItem> _menu(NodesState state) {
    final l10n = context.l10n;
    final groups = state.groups;
    final hasUngrouped = state.nodes.any((node) => node.group.isEmpty);
    return [
      PopupMenuItem(
        label: l10n.sort,
        glyph: AppGlyphs.sort,
        detail: _sortLabel(_sort),
        subItems: [
          for (final sort in NodeSort.values)
            PopupMenuItem(
              label: _sortLabel(sort),
              checked: sort == _sort,
              onPressed: () => _setSort(sort),
            ),
        ],
      ),
      PopupMenuItem(
        label: l10n.nodesOnlineFirst,
        glyph: AppGlyphs.status,
        checked: _onlineFirst,
        keepsOpen: true,
        onPressed: () => _setOnlineFirst(!_onlineFirst),
      ),
      if (groups.isNotEmpty)
        PopupMenuItem(
          label: l10n.nodesGroup,
          glyph: AppGlyphs.layers,
          detail: _group == null ? l10n.nodesAllGroups : _groupLabel(_group!),
          subItems: [
            PopupMenuItem(
              label: l10n.nodesAllGroups,
              checked: _group == null,
              onPressed: () => _setGroup(null),
            ),
            for (final group in groups)
              PopupMenuItem(
                label: group,
                checked: group == _group,
                onPressed: () => _setGroup(group),
              ),
            if (hasUngrouped)
              PopupMenuItem(
                label: l10n.nodesUngrouped,
                checked: _group == NodeFilters.ungrouped,
                onPressed: () => _setGroup(NodeFilters.ungrouped),
              ),
          ],
        ),
      PopupMenuItem(
        label: l10n.refresh,
        glyph: AppGlyphs.refresh,
        section: const PopupMenuSection(),
        onPressed: () =>
            ref.read(nodesProvider.notifier).refresh(forceNodes: true),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = ref.watch(nodesProvider);
    final query = NodeQuery(
      search: _search,
      group: _group,
      region: _region,
      status: _status,
      sort: _sort,
      onlineFirst: _onlineFirst,
    );
    final nodes = query.apply(state);
    final grid = _layout == NodeLayout.grid;
    final Widget body;
    if (state.nodes.isEmpty && state.loading) {
      body = const LoadingView();
    } else if (state.nodes.isEmpty && state.error != null) {
      body = ErrorView(
        error: state.error!,
        onRetry: () =>
            ref.read(nodesProvider.notifier).refresh(forceNodes: true),
      );
    } else if (state.nodes.isEmpty) {
      body = EmptyView(label: l10n.nodesEmpty);
    } else if (nodes.isEmpty) {
      body = EmptyView(label: l10n.nodesNoMatch);
    } else {
      body = _NodeCollection(nodes: nodes, state: state, grid: grid);
    }
    return Scaffold(
      title: l10n.navNodes,
      searchState: AppBarSearchState(
        query: _search,
        onSearch: (value) => setState(() => _search = value),
      ),
      keywords: _keywords,
      iconActions: [
        IconButtonData(
          glyph: grid ? AppGlyphs.appsList : AppGlyphs.dashboard,
          tooltip: grid ? l10n.nodesListView : l10n.nodesGridView,
          onPressed: () => _setLayout(grid ? NodeLayout.list : NodeLayout.grid),
        ),
      ],
      menuItems: _menu(state),
      body: body,
    );
  }
}

/// The nodes as full-width rows, or as cards several to a row.
class _NodeCollection extends StatelessWidget {
  const _NodeCollection({
    required this.nodes,
    required this.state,
    required this.grid,
  });

  final List<Node> nodes;
  final NodesState state;
  final bool grid;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final side = dashboardSideOf(width);
        final gap = width < 640 ? 10.0 : 14.0;
        final inner = width - side * 2;
        final int columns;
        if (grid) {
          columns = (inner / 280).floor().clamp(2, 6);
        } else {
          columns = inner >= 1100 ? 2 : 1;
        }
        final rows = (nodes.length / columns).ceil();
        final wide = !grid && inner / columns >= 600;
        return CustomScrollView(
          controller: sheetScrollController(context),
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                side,
                context.contentTopPadding,
                side,
                16 + context.bottomInset,
              ),
              sliver: SliverList.separated(
                itemCount: rows + 1,
                separatorBuilder: (context, index) => SizedBox(height: gap),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return _Summary(nodes: nodes, state: state);
                  }
                  final row = index - 1;
                  final start = row * columns;
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: gap,
                    children: [
                      for (var i = start; i < start + columns; i++)
                        Expanded(
                          child: i < nodes.length
                              ? _card(context, nodes[i], wide)
                              : const SizedBox.shrink(),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _card(BuildContext context, Node node, bool wide) {
    final status = state.statusOf(node.uuid);
    void open() => pushPage(context, NodeDetailPage(uuid: node.uuid));
    return grid
        ? NodeGridCard(node: node, status: status, onTap: open)
        : NodeCard(node: node, status: status, wide: wide, onTap: open);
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
          DashboardChip(
            label: [online, l10n.online].join(' '),
            tone: DashboardChipTone.ok,
            dot: true,
          ),
          if (offline > 0)
            DashboardChip(
              label: [offline, l10n.offline].join(' '),
              tone: DashboardChipTone.error,
              dot: true,
            ),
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

/// The name of a node, its flag and whether it is online.
class _NodeTitle extends StatelessWidget {
  const _NodeTitle({required this.node, required this.status});

  final Node node;
  final NodeStatus? status;

  @override
  Widget build(BuildContext context) {
    final online = status?.online ?? false;
    final system = _systemLine(node);
    return Row(
      spacing: 10,
      children: [
        RegionFlag(node.region, size: 24),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            spacing: 2,
            children: [
              Row(
                spacing: 6,
                children: [
                  OnlineDot(online: online),
                  Flexible(
                    child: Text(
                      node.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyle.headline.of(context),
                    ),
                  ),
                ],
              ),
              Text(
                online || status == null
                    ? (system.isEmpty ? ' ' : system)
                    : [
                        context.l10n.offline,
                        shortTime(status?.time ?? node.lastSeenAt),
                      ].join(' · '),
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

/// The tags of a node on one line, clipped where they run out of room.
class _TagLine extends StatelessWidget {
  const _TagLine({required this.tags});

  final List<NodeTag> tags;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 20,
      child: ClipRect(
        child: OverflowBox(
          alignment: AlignmentDirectional.centerStart,
          maxWidth: double.infinity,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [for (final tag in tags) NodeTagChip(tag)],
          ),
        ),
      ),
    );
  }
}

/// Speed both ways, the traffic and the uptime, as small figures.
class _Footer extends StatelessWidget {
  const _Footer({required this.node, required this.status});

  final Node node;
  final NodeStatus? status;

  @override
  Widget build(BuildContext context) {
    final status = this.status;
    final style = DashboardText.label(context);
    Widget item(Glyph glyph, String text, {Color? color}) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 3,
      children: [
        GlyphIcon(glyph, size: 13, color: color ?? style.color),
        Text(text, maxLines: 1, style: style),
      ],
    );
    final days = node.daysLeft;
    return Wrap(
      spacing: 12,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        item(
          AppGlyphs.arrowUp,
          Format.speed(status?.netOut),
          color: DashboardColors.of(context).series2,
        ),
        item(
          AppGlyphs.arrowDown,
          Format.speed(status?.netIn),
          color: context.colorScheme.primary,
        ),
        if (status != null)
          item(
            AppGlyphs.dataUsage,
            Format.bytes((status.netTotalUp ?? 0) + (status.netTotalDown ?? 0)),
          ),
        if (status?.uptime case final uptime? when status!.online)
          item(AppGlyphs.clock, Format.uptime(uptime)),
        if (days != null) ExpiryChip(daysLeft: days, short: true),
      ],
    );
  }
}

/// A node as a full-width card: its title, its usage and its traffic, with
/// the usage beside the title when [wide].
class NodeCard extends StatelessWidget {
  const NodeCard({
    super.key,
    required this.node,
    required this.status,
    this.wide = false,
    this.onTap,
  });

  final Node node;
  final NodeStatus? status;
  final bool wide;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final status = this.status;
    final online = status?.online ?? false;
    final tags = NodeTag.of(node);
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
    return DashboardCard(
      onTap: onTap,
      semanticLabel: node.displayName,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Opacity(
        opacity: online || status == null ? 1 : 0.72,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            if (wide)
              Row(
                spacing: 16,
                children: [
                  Expanded(flex: 4, child: title),
                  for (final row in usage) Expanded(flex: 2, child: row),
                ],
              )
            else ...[
              title,
              Row(
                spacing: 12,
                children: [for (final row in usage) Expanded(child: row)],
              ),
            ],
            Row(
              spacing: 10,
              children: [
                Expanded(
                  child: _Footer(node: node, status: status),
                ),
                if (tags.isNotEmpty)
                  Flexible(
                    child: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: _TagLine(tags: tags),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// A node as a card in a grid, its usage as three rings.
class NodeGridCard extends StatelessWidget {
  const NodeGridCard({
    super.key,
    required this.node,
    required this.status,
    this.onTap,
  });

  final Node node;
  final NodeStatus? status;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final status = this.status;
    final online = status?.online ?? false;
    final tags = NodeTag.of(node);
    double of(double Function(NodeStatus status) read) =>
        online ? read(status!) : 0;
    return DashboardCard(
      onTap: onTap,
      semanticLabel: node.displayName,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      child: Opacity(
        opacity: online || status == null ? 1 : 0.72,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            _NodeTitle(node: node, status: status),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Flexible(
                  child: UsageRing(
                    value: of((s) => s.cpuFraction),
                    label: l10n.nodesCpu,
                    size: 52,
                  ),
                ),
                Flexible(
                  child: UsageRing(
                    value: of((s) => s.ramFraction),
                    label: l10n.nodesMemory,
                    size: 52,
                  ),
                ),
                Flexible(
                  child: UsageRing(
                    value: of((s) => s.diskFraction),
                    label: l10n.nodesDisk,
                    size: 52,
                  ),
                ),
              ],
            ),
            _Footer(node: node, status: status),
            _TagLine(tags: tags),
          ],
        ),
      ),
    );
  }
}
