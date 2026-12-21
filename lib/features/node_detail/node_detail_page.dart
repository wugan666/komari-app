import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../api/komari_client.dart';
import '../../app/navigation.dart';
import '../../flclash/dashboard/dashboard.dart';
import '../../flclash/ui/ui.dart';
import '../../l10n/l10n.dart';
import '../../models/metrics.dart';
import '../../models/node.dart';
import '../../state/instances.dart';
import '../../state/nodes.dart';
import '../../util/json.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/stale_banner.dart';
import '../../widgets/status.dart';
import '../dashboard/speed_history.dart';
import '../exec/exec_page.dart';
import '../files/files_page.dart';
import '../manage/client_edit_page.dart';
import '../manage/client_install_page.dart';
import '../nodes/node_widgets.dart';
import '../return_route/return_route_page.dart';
import '../ssh/ssh_terminal_page.dart';
import '../terminal/terminal_page.dart';
import '../traffic/traffic_page.dart';
import 'detail_cards.dart';
import 'metric_window_dialog.dart';
import 'node_metrics.dart';

/// One node: its usage, live figures and history as FlClash's editable
/// card grid, with the node's tools in the bar for an admin.
class NodeDetailPage extends ConsumerStatefulWidget {
  const NodeDetailPage({super.key, required this.uuid});

  final String uuid;

  @override
  ConsumerState<NodeDetailPage> createState() => _NodeDetailPageState();
}

class _NodeDetailPageState extends ConsumerState<NodeDetailPage> {
  NodeMetrics? _metrics;
  final _speed = ValueNotifier(const SpeedHistory());
  late final AppLifecycleListener _lifecycle;
  bool _foreground = true;
  bool _visible = false;
  bool _hasClient = false;

  @override
  void initState() {
    super.initState();
    final client = ref.read(clientProvider);
    if (client != null) {
      _metrics = NodeMetrics(client: client, uuid: widget.uuid);
      _hasClient = true;
    }
    _lifecycle = AppLifecycleListener(
      onResume: () => _setForeground(true),
      onHide: () => _setForeground(false),
      onPause: () => _setForeground(false),
    );
    // A silent re-login brings a new client: the history goes on with it.
    ref.listenManual(clientProvider, (_, next) => _useClient(next));
    final now = ref.read(nodesProvider);
    if (now.updatedAt != null) _sample(now);
    ref.listenManual(nodesProvider, (previous, next) {
      final at = next.updatedAt;
      if (at != null && at != previous?.updatedAt) _sample(next);
    });
  }

  void _useClient(KomariClient? client) {
    _hasClient = client != null;
    final metrics = _metrics;
    if (client != null) {
      if (metrics == null) {
        setState(() => _metrics = NodeMetrics(client: client, uuid: widget.uuid));
      } else {
        metrics.client = client;
      }
    }
    _sync();
  }

  void _setForeground(bool foreground) {
    _foreground = foreground;
    _sync();
  }

  /// Whether the page is the one on top: the history waits under a pushed
  /// page (terminal, files, traffic) and catches up once uncovered.
  void _setVisible(bool visible) {
    if (visible == _visible) return;
    _visible = visible;
    // Told while dependencies settle in a build; the load notifies.
    scheduleMicrotask(_sync);
  }

  void _sync() {
    if (!mounted) return;
    _metrics?.active = _foreground && _visible && _hasClient;
  }

  void _sample(NodesState state) {
    final status = state.statusOf(widget.uuid);
    _speed.value = _speed.value.add(status?.netOut ?? 0, status?.netIn ?? 0);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _metrics?.dispose();
    _speed.dispose();
    super.dispose();
  }

  List<IconButtonData> _tools(BuildContext context, Node node) {
    final l10n = context.l10n;
    return [
      IconButtonData(
        glyph: AppGlyphs.code,
        tooltip: l10n.detailTerminal,
        onPressed: () => pushPage(context, TerminalPage(node: node)),
      ),
      IconButtonData(
        glyph: AppGlyphs.importFile,
        tooltip: l10n.detailFiles,
        onPressed: () => pushPage(context, FilesPage(node: node)),
      ),
    ];
  }

  /// The node as admin:getClient has it: the list's copy lacks fields (the
  /// private remark) that the edit page would otherwise save back empty.
  Future<void> _editClient(Node node) async {
    final client = ref.read(clientProvider);
    if (client == null) return;
    try {
      final full = Node(Map<String, dynamic>.of(asMap(await client.call('admin:getClient', {'uuid': node.uuid}))));
      if (!mounted) return;
      final saved = await pushPage<bool>(context, ClientEditPage(node: full));
      if (saved == true) unawaited(ref.read(nodesProvider.notifier).refresh(forceNodes: true));
    } catch (e) {
      Dialogs.error(e);
    }
  }

  Future<void> _showInstall(Node node) async {
    final client = ref.read(clientProvider);
    if (client == null) return;
    try {
      final token = asString(asMap(await client.call('admin:getClientToken', {'uuid': node.uuid}))['token']) ?? '';
      if (mounted) unawaited(pushPage(context, ClientInstallPage(nodeName: node.displayName, token: token)));
    } catch (e) {
      Dialogs.error(e);
    }
  }

  List<PopupMenuItem> _menu(BuildContext context, Node node, bool admin) {
    final l10n = context.l10n;
    final ip = node.ipv4 ?? node.ipv6;
    return [
      if (admin) ...[
        PopupMenuItem(label: l10n.manageEditInfo, glyph: AppGlyphs.edit, onPressed: () => _editClient(node)),
        PopupMenuItem(
          label: l10n.execTitle,
          glyph: AppGlyphs.send,
          onPressed: () => pushPage(context, ExecPage(nodes: [node.uuid])),
        ),
        PopupMenuItem(label: l10n.manageInstallCommand, glyph: AppGlyphs.code, onPressed: () => _showInstall(node)),
        if (ip != null && ip.isNotEmpty)
          PopupMenuItem(
            label: l10n.sshConnectNode,
            glyph: AppGlyphs.link,
            onPressed: () => pushPage(context, SshTerminalPage(initialInput: 'ssh root@$ip')),
          ),
        PopupMenuItem(
          label: l10n.detailTraffic,
          glyph: AppGlyphs.dataUsage,
          section: const PopupMenuSection(),
          onPressed: () => pushPage(context, TrafficPage(node: node)),
        ),
        PopupMenuItem(
          label: l10n.detailReturnRoute,
          glyph: AppGlyphs.radar,
          onPressed: () => pushPage(context, ReturnRoutePage(node: node)),
        ),
      ],
      PopupMenuItem(
        label: l10n.refresh,
        glyph: AppGlyphs.refresh,
        section: admin ? const PopupMenuSection() : null,
        onPressed: () {
          _metrics?.load();
          ref.read(nodesProvider.notifier).refresh(forceNodes: true);
        },
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final node = ref.watch(nodesProvider.select((state) => state.node(widget.uuid)));
    final loading = ref.watch(nodesProvider.select((state) => state.nodes.isEmpty && state.loading));
    final metrics = _metrics;
    if (node == null || metrics == null) {
      return _RouteVisibility(
        onChanged: _setVisible,
        child: Scaffold(
          title: '',
          body: loading ? const LoadingView() : EmptyView(label: l10n.detailNotFound),
        ),
      );
    }
    final admin = ref.watch(clientProvider)?.isAdmin ?? false;
    return _RouteVisibility(
      onChanged: _setVisible,
      child: NodeDetailScope(
        uuid: widget.uuid,
        metrics: metrics,
        speed: _speed,
        child: ListenableBuilder(
          listenable: metrics,
          builder: (context, _) => DashboardView(
            scope: 'node',
            cards: nodeDetailCards,
            defaults: nodeDetailDefaults,
            title: node.displayName,
            isLoading: metrics.loading,
            iconActions: admin ? _tools(context, node) : const [],
            menuItems: _menu(context, node, admin),
            header: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const StaleBanner(padding: EdgeInsets.only(bottom: 8)),
                _Header(node: node, metrics: metrics),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Tells [onChanged] whether its route is the current one with tickers on:
/// false while another page or a dialog is pushed over it, or its tab is
/// put away.
class _RouteVisibility extends StatefulWidget {
  const _RouteVisibility({required this.onChanged, required this.child});

  final ValueChanged<bool> onChanged;
  final Widget child;

  @override
  State<_RouteVisibility> createState() => _RouteVisibilityState();
}

class _RouteVisibilityState extends State<_RouteVisibility> {
  bool? _visible;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = (ModalRoute.isCurrentOf(context) ?? true) && TickerMode.valuesOf(context).enabled;
    if (visible == _visible) return;
    _visible = visible;
    widget.onChanged(visible);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Who the node is, then the range its history covers.
class _Header extends ConsumerWidget {
  const _Header({required this.node, required this.metrics});

  final Node node;
  final NodeMetrics metrics;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final online = ref.watch(nodesProvider.select((state) => state.isOnline(node.uuid)));
    final system = [?node.os, ?node.arch].where((part) => part.isNotEmpty).join(' · ');
    final tags = NodeTag.of(node);
    final days = node.daysLeft;
    final error = metrics.error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Row(
          spacing: 12,
          children: [
            RegionFlag(node.region, size: 34),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Row(
                    spacing: 6,
                    children: [
                      OnlineDot(online: online, size: 9),
                      Flexible(
                        child: Text(
                          node.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyle.title3.of(context, emphasized: true),
                        ),
                      ),
                    ],
                  ),
                  if (system.isNotEmpty)
                    Text(system, maxLines: 1, overflow: TextOverflow.ellipsis, style: DashboardText.label(context)),
                ],
              ),
            ),
            if (days != null) ExpiryChip(daysLeft: days),
          ],
        ),
        if (tags.isNotEmpty) Wrap(spacing: 4, runSpacing: 4, children: [for (final tag in tags) NodeTagChip(tag)]),
        SegmentedControl(
          segments: metricRangeSegments(context),
          value: metrics.range,
          onChanged: (range) => metrics.range = range,
        ),
        _HistoryOptions(metrics: metrics),
        if (error != null)
          DashboardBlock(
            radius: DashboardCorner.badge,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              spacing: 8,
              children: [
                GlyphIcon(AppGlyphs.warning, size: 16, color: DashboardColors.of(context).error),
                Expanded(
                  child: Text(error, maxLines: 3, overflow: TextOverflow.ellipsis, style: DashboardText.label(context)),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Under the range control: a custom window of history and, where the panel
/// takes one, how the points of a bucket are folded.
class _HistoryOptions extends StatelessWidget {
  const _HistoryOptions({required this.metrics});

  final NodeMetrics metrics;

  static final _format = DateFormat('MM-dd HH:mm');

  Future<void> _pickWindow() async {
    final now = DateTime.now();
    final end = DateTime(now.year, now.month, now.day, now.hour, now.minute);
    final initial = metrics.window ?? MetricWindow(end.subtract(metrics.range.span ?? const Duration(days: 1)), end);
    final window = await pickMetricWindow(initial: initial, retention: metrics.retention);
    if (window != null) metrics.showWindow(window);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = DashboardColors.of(context);
    final custom = metrics.range == MetricRange.custom;
    final window = metrics.window;
    final label = DashboardText.label(context);
    final chosen = label.copyWith(color: context.colorScheme.primary);
    return Row(
      spacing: 8,
      children: [
        Expanded(
          child: DashboardBlock(
            radius: DashboardCorner.badge,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            color: custom ? context.colorScheme.primary.withValues(alpha: 0.14) : null,
            onTap: () => unawaited(_pickWindow()),
            semanticLabel: l10n.detailRangeCustom,
            child: Row(
              spacing: 6,
              children: [
                GlyphIcon(AppGlyphs.clock, size: 14, color: custom ? chosen.color : label.color),
                Flexible(
                  child: Text(
                    custom && window != null
                        ? [_format.format(window.start), _format.format(window.end)].join(' – ')
                        : l10n.detailRangeCustom,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: custom ? chosen : label,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (metrics.aggregationSupported)
          PopupAnchor(
            targetBuilder: (open) => DashboardBlock(
              radius: DashboardCorner.badge,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              color: colors.tone,
              onTap: open,
              semanticLabel: l10n.detailAggregation,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 4,
                children: [
                  Text(metricAggregationLabel(context, metrics.aggregation), style: label),
                  GlyphIcon(AppGlyphs.chevronDown, size: 12, color: label.color),
                ],
              ),
            ),
            popupBuilder: (_) => PopupMenu(
              items: [
                for (final aggregation in MetricAggregation.values)
                  PopupMenuItem(
                    label: metricAggregationLabel(context, aggregation),
                    section: aggregation == MetricAggregation.values.first
                        ? PopupMenuSection(title: l10n.detailAggregation)
                        : null,
                    checked: aggregation == metrics.aggregation,
                    onPressed: () => metrics.aggregation = aggregation,
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
